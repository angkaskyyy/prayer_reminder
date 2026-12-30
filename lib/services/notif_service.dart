import 'dart:isolate';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:prayer_reminder/services/prayer_service.dart';
import 'package:audioplayers/audioplayers.dart';

const String _kAdzanStopPortName = 'prayer_adzan_stop_port';

@pragma('vm:entry-point')
Future<void> notificationTapBackground(NotificationResponse response) async {
  if (response.actionId == 'stop_adzan') {
    final SendPort? sendPort =
        IsolateNameServer.lookupPortByName(_kAdzanStopPortName);
    sendPort?.send('stop');
    await NotifService.instance.stopAdzanAudio();
    if (response.id != null) {
      await FlutterLocalNotificationsPlugin().cancel(id: response.id!);
    }
  }
}

class NotifService {
  NotifService._();
  static final NotifService instance = NotifService._();

  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();
  static final AudioPlayer _adzanPlayer = AudioPlayer();
  static final ReceivePort _stopReceivePort = ReceivePort();
  static bool _initialized = false;
  static bool _portRegistered = false;

  static void _registerStopPort() {
    if (_portRegistered) return;
    IsolateNameServer.removePortNameMapping(_kAdzanStopPortName);
    IsolateNameServer.registerPortWithName(
      _stopReceivePort.sendPort,
      _kAdzanStopPortName,
    );
    _stopReceivePort.listen((message) async {
      if (message == 'stop') {
        await instance.stopAdzanAudio();
      }
    });
    _portRegistered = true;
  }

  static Future<void> init() async {
    _registerStopPort();
    if (_initialized) return;
    try {
      tz.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));

      await _adzanPlayer.setAudioContext(
        AudioContext(
          android: AudioContextAndroid(
            isSpeakerphoneOn: false,
            stayAwake: true,
            contentType: AndroidContentType.sonification,
            usageType: AndroidUsageType.alarm,
            audioFocus: AndroidAudioFocus.gainTransient,
          ),
        ),
      );
    } catch (e) {
      debugPrint('Init timezone/audio error: $e');
    }

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);

    await _notificationsPlugin.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: _handleNotificationResponse,
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );

    final androidImpl =
        _notificationsPlugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    try {
      await androidImpl?.requestNotificationsPermission();
      await androidImpl?.requestExactAlarmsPermission();
    } catch (e) {
      debugPrint('Permission request error: $e');
    }

    await _createNotificationChannels();
    _initialized = true;
  }

  static Future<void> _handleNotificationResponse(
    NotificationResponse response,
  ) async {
    if (response.actionId == 'stop_adzan') {
      final SendPort? sendPort =
          IsolateNameServer.lookupPortByName(_kAdzanStopPortName);
      sendPort?.send('stop');
      await instance.stopAdzanAudio();
      if (response.id != null) {
        await _notificationsPlugin.cancel(id: response.id!);
      }
    }
  }

  Future<void> playAdzanAudio(String prayerName) async {
    _registerStopPort();
    final fileName =
        prayerName == 'Subuh' ? 'adzan_subuh.mp3' : 'adzan_normal.mp3';
    await _adzanPlayer.stop();
    await _adzanPlayer.play(AssetSource('audio/$fileName'));
  }

  Future<void> stopAdzanAudio() async {
    try {
      await _adzanPlayer.stop();
    } catch (e) {
      debugPrint('Stop adzan error: $e');
    }
  }

  static Future<void> _createNotificationChannels() async {
    final androidImpl =
        _notificationsPlugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (androidImpl == null) return;

    const channels = [
      AndroidNotificationChannel(
        'prayer_adzan_silent_v4',
        'Adzan (Pemutar Khusus)',
        description: 'Pengingat adzan dengan pemutar audio khusus',
        importance: Importance.max,
        playSound: false,
      ),
      AndroidNotificationChannel(
        'prayer_standar_v4',
        'Bunyi Notifikasi Standar',
        description: 'Bunyi notifikasi standar perangkat',
        importance: Importance.high,
        playSound: true,
      ),
      AndroidNotificationChannel(
        'prayer_silent_v4',
        'Hanya Notifikasi (Senyap)',
        description: 'Banner notifikasi tanpa suara',
        importance: Importance.high,
        playSound: false,
      ),
    ];

    for (final channel in channels) {
      try {
        await androidImpl.createNotificationChannel(channel);
      } catch (e) {
        debugPrint('Channel creation failed (${channel.id}): $e');
      }
    }
  }

  static String _channelIdFor(String type) {
    if (type == 'standar') return 'prayer_standar_v4';
    if (type == 'silent') return 'prayer_silent_v4';
    return 'prayer_adzan_silent_v4';
  }

  static String _channelNameFor(String channelId) {
    switch (channelId) {
      case 'prayer_adzan_silent_v4':
        return 'Adzan (Pemutar Khusus)';
      case 'prayer_standar_v4':
        return 'Bunyi Notifikasi Standar';
      default:
        return 'Hanya Notifikasi (Senyap)';
    }
  }

  static AndroidNotificationDetails _buildAndroidDetails({
    required String notifType,
    required String channelId,
  }) {
    final isAdzan = notifType == 'adzan';

    return AndroidNotificationDetails(
      channelId,
      _channelNameFor(channelId),
      importance: Importance.max,
      priority: Priority.max,
      category: isAdzan
          ? AndroidNotificationCategory.alarm
          : AndroidNotificationCategory.reminder,
      playSound: notifType == 'standar',
      ongoing: isAdzan,
      autoCancel: !isAdzan,
      actions: isAdzan
          ? const <AndroidNotificationAction>[
              AndroidNotificationAction(
                'stop_adzan',
                'Stop Adzan',
                showsUserInterface: false,
                cancelNotification: true,
              ),
            ]
          : null,
    );
  }

  static Future<void> scheduleAllDailyPrayers() async {
    try {
      await init();
      await _notificationsPlugin.cancelAll();

      final prefs = await SharedPreferences.getInstance();
      final loc = await PrayerService.getLocation();
      final cityName = (loc['city_name'] ?? 'Kab. Kediri').toString();
      final lat = (loc['latitude'] as num?)?.toDouble() ?? -7.8167;
      final lon = (loc['longitude'] as num?)?.toDouble() ?? 112.0114;
      final now = DateTime.now();

      for (int dayOffset = 0; dayOffset <= 1; dayOffset++) {
        final targetDate = now.add(Duration(days: dayOffset));
        final times = await PrayerService.getPrayerTimes(
          latitude: lat,
          longitude: lon,
          date: targetDate,
          cityName: cityName,
        );

        final scheduleMap = <String, DateTime>{
          'Subuh': times.fajr,
          'Dzuhur': times.dhuhr,
          'Ashar': times.asr,
          'Maghrib': times.maghrib,
          'Isya': times.isha,
        };

        int idx = 0;
        for (final entry in scheduleMap.entries) {
          idx++;
          final prayerName = entry.key;
          final schedTime = entry.value;

          if (!schedTime.isAfter(now)) continue;

          final notifType =
              prefs.getString('notif_type_$prayerName') ?? 'adzan';
          final channelId = _channelIdFor(notifType);
          final notifId = (dayOffset * 10) + idx;
          final tzTime = tz.TZDateTime.from(schedTime, tz.local);

          await _notificationsPlugin.zonedSchedule(
            id: notifId,
            title: 'Waktu Sholat $prayerName',
            body:
                'Telah masuk waktu sholat $prayerName untuk wilayah $cityName.',
            scheduledDate: tzTime,
            notificationDetails: NotificationDetails(
              android: _buildAndroidDetails(
                notifType: notifType,
                channelId: channelId,
              ),
            ),
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          );
        }
      }
    } catch (e) {
      debugPrint('Schedule prayers error: $e');
    }
  }

  static Future<void> showTestNotification(
    String prayerName,
    String notifType,
  ) async {
    await init();
    final channelId = _channelIdFor(notifType);

    if (notifType == 'adzan') {
      await instance.playAdzanAudio(prayerName);
    }

    await _notificationsPlugin.show(
      id: 999,
      title: 'Tes Suara Sholat $prayerName',
      body: 'Tekan Stop Adzan untuk menghentikan suara adzan.',
      notificationDetails: NotificationDetails(
        android: _buildAndroidDetails(
          notifType: notifType,
          channelId: channelId,
        ),
      ),
    );
  }

  Future<void> showInstantTest({
    required bool isLiquid,
    required String language,
  }) async {
    await showTestNotification(isLiquid ? 'Subuh' : 'Dzuhur', 'adzan');
  }

  Future<void> cancelSeries(int id) async {}

  Future<void> scheduleMedicationSeries({
    required int medicationId,
    required String name,
    required String doseSummary,
    required String timeStr,
    required String startDateStr,
    required int totalDoses,
    required bool isLiquid,
  }) async {}
}