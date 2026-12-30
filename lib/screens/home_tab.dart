import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'package:prayer_reminder/main.dart';
import 'package:prayer_reminder/services/prayer_service.dart';
import 'package:prayer_reminder/widgets/location_selector.dart';
import 'package:prayer_reminder/services/notif_service.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  String _cityName = 'Loading...';
  double _lat = -7.8167;
  double _lon = 112.0114;
  String _userName = 'User';
  String _userGender = 'pria';
  HybridPrayerTimes? _todayPrayerTimes;
  HybridPrayerTimes? _prayerTimes;
  DateTime _selectedDate = DateTime.now();
  DateTime _firstInstallDate = DateTime.now();
  Timer? _timer;
  final Map<String, Map<String, dynamic>> _prayerStatuses = {};
  final Map<String, String> _notifTypes = {};

  bool get _isDark => appThemeNotifier.value == ThemeMode.dark;
  bool get _isEn => appLangNotifier.value == 'en';

  Color get _bgColor =>
      _isDark ? const Color(0xFF081C14) : const Color(0xFFF3F7F5);
  Color get _cardColor => _isDark ? const Color(0xFF102D21) : Colors.white;
  Color get _innerSurfaceColor =>
      _isDark ? const Color(0xFF081C14) : const Color(0xFFE9F2EE);
  Color get _textColor => _isDark ? Colors.white : const Color(0xFF081C14);
  Color get _subTextColor => _isDark ? Colors.white70 : Colors.black54;
  Color get _mutedTextColor => _isDark ? Colors.white60 : Colors.black45;
  Color get _tealAccent =>
      _isDark ? const Color(0xFF4FD1C5) : const Color(0xFF0F766E);
  Color get _goldAccent =>
      _isDark ? const Color(0xFFD4AF37) : const Color(0xFFB48A1E);
  Color get _dividerColor => _isDark ? Colors.white12 : Colors.black12;

  @override
  void initState() {
    super.initState();
    _loadData();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  bool get _isMaleFriday =>
      _userGender == 'pria' && _selectedDate.weekday == DateTime.friday;

  String _localizedPrayerTitle(String key) {
    if (!_isEn) return 'Sholat $key';
    switch (key) {
      case 'Subuh':
        return 'Fajr Prayer';
      case "Jum'at":
        return 'Jumu\'ah Prayer';
      case 'Dzuhur':
        return 'Dhuhr Prayer';
      case 'Ashar':
        return 'Asr Prayer';
      case 'Maghrib':
        return 'Maghrib Prayer';
      case 'Isya':
        return 'Isha Prayer';
      default:
        return '$key Prayer';
    }
  }

  String _localizedPrayerShort(String key) {
    if (!_isEn) return key;
    switch (key) {
      case 'Subuh':
        return 'Fajr';
      case "Jum'at":
        return 'Jumu\'ah';
      case 'Dzuhur':
        return 'Dhuhr';
      case 'Ashar':
        return 'Asr';
      case 'Maghrib':
        return 'Maghrib';
      case 'Isya':
        return 'Isha';
      default:
        return key;
    }
  }

  Future<void> _loadData() async {
    final locData = await PrayerService.getLocation();
    final prefs = await SharedPreferences.getInstance();

    final installStr = prefs.getString('first_install_date');
    DateTime installDate;
    if (installStr == null) {
      final now = DateTime.now();
      installDate = DateTime(now.year, now.month, now.day);
      await prefs.setString(
        'first_install_date',
        DateFormat('yyyy-MM-dd').format(installDate),
      );
    } else {
      installDate = DateTime.parse(installStr);
    }

    const names = ['Subuh', "Jum'at", 'Dzuhur', 'Ashar', 'Maghrib', 'Isya'];
    final Map<String, String> loadedNotifs = {};
    for (final name in names) {
      final fallbackKey =
          name == "Jum'at" ? 'notif_type_Dzuhur' : 'notif_type_$name';
      loadedNotifs[name] = prefs.getString('notif_type_$name') ??
          prefs.getString(fallbackKey) ??
          'adzan';
    }

    final rawCity = (locData['city_name'] ?? 'Kab. Kediri').toString();

    if (!mounted) return;
    setState(() {
      _cityName = PrayerService.formatCityDisplayName(rawCity);
      _lat = (locData['latitude'] as num?)?.toDouble() ?? -7.8167;
      _lon = (locData['longitude'] as num?)?.toDouble() ?? 112.0114;
      _userName = prefs.getString('user_name') ?? 'User';
      _userGender = prefs.getString('user_gender') ?? 'pria';
      _firstInstallDate = installDate;
      _notifTypes
        ..clear()
        ..addAll(loadedNotifs);
    });

    await _updatePrayerTimes();
    await NotifService.scheduleAllDailyPrayers();
  }

  Future<void> _updatePrayerTimes() async {
    final prefs = await SharedPreferences.getInstance();
    final currentGender = prefs.getString('user_gender') ?? _userGender;
    final currentName = prefs.getString('user_name') ?? _userName;

    final todayTimes = await PrayerService.getPrayerTimes(
      latitude: _lat,
      longitude: _lon,
      date: DateTime.now(),
      cityName: _cityName,
    );
    final selectedTimes = await PrayerService.getPrayerTimes(
      latitude: _lat,
      longitude: _lon,
      date: _selectedDate,
      cityName: _cityName,
    );
    if (!mounted) return;
    setState(() {
      _userGender = currentGender;
      _userName = currentName;
      _todayPrayerTimes = todayTimes;
      _prayerTimes = selectedTimes;
    });
    await _loadStatuses();
  }

  Future<void> _loadStatuses() async {
    const names = ['Subuh', "Jum'at", 'Dzuhur', 'Ashar', 'Maghrib', 'Isya'];
    final Map<String, Map<String, dynamic>> loaded = {};
    for (final name in names) {
      loaded[name] = await PrayerService.getPrayerStatus(_selectedDate, name);
    }
    if (!mounted) return;
    setState(() {
      _prayerStatuses
        ..clear()
        ..addAll(loaded);
    });
  }

  Future<void> _saveNotifType(String prayerName, String type) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('notif_type_$prayerName', type);
    if (prayerName == "Jum'at") {
      await prefs.setString('notif_type_Dzuhur', type);
    }
    if (mounted) {
      setState(() {
        _notifTypes[prayerName] = type;
      });
    }
    await NotifService.scheduleAllDailyPrayers();
  }

  String _getNotifLabel(String type) {
    switch (type) {
      case 'standar':
        return _isEn ? 'Default Notification Sound' : 'Bunyi Notifikasi Standar';
      case 'silent':
        return _isEn ? 'Notification Only' : 'Hanya Notifikasi';
      case 'adzan':
      default:
        return 'Adzan';
    }
  }

  Future<void> _showNotifSettingSheet(String prayerName) async {
    final currentType = _notifTypes[prayerName] ?? 'adzan';
    final localizedTitle = _localizedPrayerTitle(prayerName);

    await showModalBottomSheet(
      context: context,
      backgroundColor: _cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      _isEn
                          ? 'Notification Type • $localizedTitle'
                          : 'Tipe Notifikasi $localizedTitle',
                      style: TextStyle(
                        color: _textColor,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () async {
                      try {
                        await NotifService.showTestNotification(
                          prayerName == "Jum'at" ? 'Dzuhur' : prayerName,
                          _notifTypes[prayerName] ?? currentType,
                        );
                      } catch (e) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              _isEn
                                  ? 'Sound test failed: $e'
                                  : 'Gagal tes suara: $e',
                            ),
                          ),
                        );
                      }
                    },
                    icon: Icon(
                      Icons.volume_up,
                      color: _tealAccent,
                      size: 18,
                    ),
                    label: Text(
                      _isEn ? 'Test Sound' : 'Tes Suara',
                      style: TextStyle(
                        color: _tealAccent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                _isEn
                    ? 'Choose reminder alert when prayer time arrives'
                    : 'Pilih jenis pengingat saat waktu sholat tiba',
                style: TextStyle(color: _mutedTextColor, fontSize: 12),
              ),
              const SizedBox(height: 14),
              _buildNotifOptionTile(
                ctx: ctx,
                prayerName: prayerName,
                type: 'adzan',
                currentType: currentType,
                icon: Icons.mosque_outlined,
                title: 'Adzan',
                subtitle: _isEn
                    ? 'Play adzan audio when prayer time enters'
                    : 'Memutar suara adzan saat masuk waktu sholat',
              ),
              _buildNotifOptionTile(
                ctx: ctx,
                prayerName: prayerName,
                type: 'standar',
                currentType: currentType,
                icon: Icons.notifications_active_outlined,
                title: _isEn
                    ? 'Default Notification Sound'
                    : 'Bunyi Notifikasi Standar',
                subtitle: _isEn
                    ? 'Standard system notification sound & vibration'
                    : 'Bunyi notifikasi bawaan HP dan getar',
              ),
              _buildNotifOptionTile(
                ctx: ctx,
                prayerName: prayerName,
                type: 'silent',
                currentType: currentType,
                icon: Icons.notifications_none_outlined,
                title: _isEn ? 'Notification Only' : 'Hanya Notifikasi',
                subtitle: _isEn
                    ? 'Show silent notification banner without sound'
                    : 'Muncul banner notifikasi senyap tanpa suara',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNotifOptionTile({
    required BuildContext ctx,
    required String prayerName,
    required String type,
    required String currentType,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final isSelected = type == currentType;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: isSelected
              ? _tealAccent.withAlpha(45)
              : _innerSurfaceColor,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(
          icon,
          color: isSelected ? _tealAccent : _subTextColor,
        ),
      ),
      title: Text(
        title,
        style: TextStyle(
          color: isSelected ? _tealAccent : _textColor,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(color: _mutedTextColor, fontSize: 12),
      ),
      trailing: isSelected
          ? Icon(Icons.check_circle, color: _tealAccent)
          : Icon(Icons.radio_button_unchecked, color: _mutedTextColor),
      onTap: () {
        Navigator.pop(ctx);
        _saveNotifType(prayerName, type);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEn
                  ? '${_localizedPrayerShort(prayerName)} notification set to: $title'
                  : 'Notifikasi $prayerName diatur ke: $title',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      },
    );
  }

  DateTime _getEndTimeForPrayer(String prayerName, HybridPrayerTimes times) {
    switch (prayerName) {
      case 'Subuh':
        return times.sunrise;
      case "Jum'at":
        return times.dhuhr.add(const Duration(hours: 1));
      case 'Dzuhur':
        return times.asr;
      case 'Ashar':
        return times.maghrib;
      case 'Maghrib':
        return times.isha;
      case 'Isya':
      default:
        return times.fajr.add(const Duration(days: 1));
    }
  }

  Future<void> _saveWithJumatSync({
    required String prayerName,
    required String status,
    required String time,
    required String reason,
    required bool perluQodho,
  }) async {
    await PrayerService.savePrayerStatus(
      _selectedDate,
      prayerName,
      status,
      time,
      reason,
      perluQodho,
    );

    if (prayerName == "Jum'at") {
      if (status == 'DILAKSANAKAN' || status == 'TERQODHO') {
        await PrayerService.savePrayerStatus(
          _selectedDate,
          'Dzuhur',
          'DILAKSANAKAN',
          time,
          "Melaksanakan Sholat Jum'at",
          false,
        );
      } else if (status == 'PENDING') {
        final dzuhurStatus =
            await PrayerService.getPrayerStatus(_selectedDate, 'Dzuhur');
        if (dzuhurStatus['reason'] == "Melaksanakan Sholat Jum'at") {
          await PrayerService.savePrayerStatus(
            _selectedDate,
            'Dzuhur',
            'PENDING',
            '',
            '',
            false,
          );
        }
      }
    }

    await _loadStatuses();
  }

  Future<void> _handleSudah(
    String prayerName,
    DateTime prayerTime,
    DateTime endTime,
    bool isTerlewat,
  ) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selected = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
    );

    if (selected.isAfter(today) ||
        (selected.isAtSameMomentAs(today) && now.isBefore(prayerTime))) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEn
                ? 'Prayer time has not started yet'
                : 'Waktu sholat belum masuk',
          ),
        ),
      );
      return;
    }

    if (isTerlewat && prayerName != "Jum'at") {
      await _showTerlewatSheet(prayerName, prayerTime, endTime);
    } else {
      final diff = now.difference(prayerTime);
      if (diff.inMinutes >= 0 && diff.inMinutes <= 30) {
        await _saveWithJumatSync(
          prayerName: prayerName,
          status: 'DILAKSANAKAN',
          time: DateFormat('HH.mm').format(now),
          reason: '',
          perluQodho: false,
        );
      } else {
        await _showKapanAndaSholatSheet(prayerName, prayerTime, endTime);
      }
    }
  }

  Future<void> _showKapanAndaSholatSheet(
    String prayerName,
    DateTime prayerTime,
    DateTime endTime,
  ) async {
    final now = DateTime.now();
    final schedStr = DateFormat('HH.mm').format(prayerTime);
    final nowStr = DateFormat('HH.mm').format(now);
    final shortName = _localizedPrayerShort(prayerName);

    await showModalBottomSheet(
      context: context,
      backgroundColor: _cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _isEn
                    ? 'When did you pray $shortName?'
                    : 'Kapan anda sholat $prayerName?',
                style: TextStyle(
                  color: _textColor,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.alarm_on, color: _tealAccent),
                title: Text(
                  _isEn
                      ? 'On schedule ($schedStr)'
                      : 'Sesuai Jadwal ($schedStr)',
                  style: TextStyle(color: _textColor),
                ),
                onTap: () async {
                  await _saveWithJumatSync(
                    prayerName: prayerName,
                    status: 'DILAKSANAKAN',
                    time: schedStr,
                    reason: '',
                    perluQodho: false,
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.check_circle_outline, color: _tealAccent),
                title: Text(
                  _isEn ? 'Right now ($nowStr)' : 'Saat ini ($nowStr)',
                  style: TextStyle(color: _textColor),
                ),
                onTap: () async {
                  await _saveWithJumatSync(
                    prayerName: prayerName,
                    status: 'DILAKSANAKAN',
                    time: nowStr,
                    reason: '',
                    perluQodho: false,
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.access_time, color: _goldAccent),
                title: Text(
                  _isEn ? 'Specific time' : 'Jam spesifik',
                  style: TextStyle(color: _textColor),
                ),
                onTap: () async {
                  final picked = await showTimePicker(
                    context: ctx,
                    initialTime: TimeOfDay.now(),
                  );
                  if (picked != null) {
                    final pickedDt = DateTime(
                      _selectedDate.year,
                      _selectedDate.month,
                      _selectedDate.day,
                      picked.hour,
                      picked.minute,
                    );
                    final isLate =
                        pickedDt.isAfter(endTime) && prayerName != "Jum'at";
                    final formatted =
                        '${picked.hour.toString().padLeft(2, '0')}.${picked.minute.toString().padLeft(2, '0')}';
                    final qodhoStamp =
                        '${DateFormat('d MMM yyyy').format(_selectedDate)} pukul $formatted';
                    await _saveWithJumatSync(
                      prayerName: prayerName,
                      status: isLate ? 'TERQODHO' : 'DILAKSANAKAN',
                      time: isLate ? qodhoStamp : formatted,
                      reason: '',
                      perluQodho: false,
                    );
                    if (ctx.mounted) Navigator.pop(ctx);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showTerlewatSheet(
    String prayerName,
    DateTime prayerTime,
    DateTime endTime,
  ) async {
    final now = DateTime.now();
    final nowStamp =
        '${DateFormat('d MMM yyyy').format(now)} pukul ${DateFormat('HH.mm').format(now)}';
    final schedStr = DateFormat('HH.mm').format(prayerTime);

    await showModalBottomSheet(
      context: context,
      backgroundColor: _cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _isEn ? 'This prayer was missed' : 'Sholat ini terlewat',
                style: TextStyle(
                  color: _textColor,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.history, color: _goldAccent),
                title: Text(
                  _isEn
                      ? 'Make up now ($nowStamp)'
                      : 'Qodho sekarang ($nowStamp)',
                  style: TextStyle(color: _textColor),
                ),
                onTap: () async {
                  await _saveWithJumatSync(
                    prayerName: prayerName,
                    status: 'TERQODHO',
                    time: nowStamp,
                    reason: '',
                    perluQodho: false,
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.event_available, color: _tealAccent),
                title: Text(
                  _isEn
                      ? 'Choose specific date & time'
                      : 'Pilih tanggal dan jam spesifik',
                  style: TextStyle(color: _textColor),
                ),
                onTap: () async {
                  final pickedDate = await showDatePicker(
                    context: ctx,
                    initialDate: DateTime.now(),
                    firstDate: _firstInstallDate,
                    lastDate: DateTime.now(),
                  );
                  if (pickedDate == null || !ctx.mounted) return;

                  final pickedTime = await showTimePicker(
                    context: ctx,
                    initialTime: TimeOfDay.now(),
                  );
                  if (pickedTime == null) return;

                  final pickedDt = DateTime(
                    pickedDate.year,
                    pickedDate.month,
                    pickedDate.day,
                    pickedTime.hour,
                    pickedTime.minute,
                  );
                  final isOnTime = !pickedDt.isBefore(prayerTime) &&
                      !pickedDt.isAfter(endTime);
                  final jamStr =
                      '${pickedTime.hour.toString().padLeft(2, '0')}.${pickedTime.minute.toString().padLeft(2, '0')}';
                  final fullStamp =
                      '${DateFormat('d MMM yyyy').format(pickedDate)} pukul $jamStr';

                  await _saveWithJumatSync(
                    prayerName: prayerName,
                    status: isOnTime ? 'DILAKSANAKAN' : 'TERQODHO',
                    time: isOnTime ? jamStr : fullStamp,
                    reason: '',
                    perluQodho: false,
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.alarm_on, color: _tealAccent),
                title: Text(
                  _isEn
                      ? 'On schedule ($schedStr)'
                      : 'Sesuai jadwal ($schedStr)',
                  style: TextStyle(color: _textColor),
                ),
                onTap: () async {
                  await _saveWithJumatSync(
                    prayerName: prayerName,
                    status: 'DILAKSANAKAN',
                    time: schedStr,
                    reason: '',
                    perluQodho: false,
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showCustomReasonDialog(String prayerName) async {
    final reasonController = TextEditingController();
    final isJumat = prayerName == "Jum'at";
    final shortName = _localizedPrayerShort(prayerName);

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _cardColor,
        title: Text(
          isJumat
              ? (_isEn
                  ? 'Reason for Missing Jumu\'ah'
                  : "Alasan Tidak Sholat Jum'at")
              : (_isEn
                  ? 'Reason for Missing $shortName'
                  : 'Alasan Tidak Sholat $prayerName'),
          style: TextStyle(color: _textColor, fontSize: 17),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: reasonController,
              style: TextStyle(color: _textColor),
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: _isEn
                    ? 'e.g., Sick, Traveling, Overslept...'
                    : 'Contoh: Sakit, Safar, Ketiduran, Lupa...',
                hintStyle: TextStyle(color: _mutedTextColor, fontSize: 13),
                filled: true,
                fillColor: _innerSurfaceColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              isJumat
                  ? (_isEn
                      ? 'Per fiqh rules, missing Jumu\'ah prayer requires performing/making up Dhuhr prayer.'
                      : "Sesuai fiqih, jika tidak Sholat Jum'at maka wajib melaksanakan/mengqodho Sholat Dzuhur.")
                  : (_isEn
                      ? 'Per fiqh rules, excuses other than menstruation require Qadha and will be added to Qadha Tracker.'
                      : 'Sesuai fiqih, alasan selain haid/nifas wajib diqodho dan akan masuk ke daftar Qadha.'),
              style: TextStyle(color: _goldAccent, fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              _isEn ? 'Cancel' : 'Batal',
              style: TextStyle(color: _subTextColor),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _tealAccent,
              foregroundColor:
                  _isDark ? const Color(0xFF081C14) : Colors.white,
            ),
            onPressed: () async {
              final reasonText = reasonController.text.trim().isEmpty
                  ? 'Uzur lainnya'
                  : reasonController.text.trim();

              final bool wajibQodho = !isJumat;

              await _saveWithJumatSync(
                prayerName: prayerName,
                status: 'TIDAK SHOLAT',
                time: '',
                reason: reasonText,
                perluQodho: wajibQodho,
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(_isEn ? 'Save' : 'Simpan'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleTidakSholat(String prayerName) async {
    if (_userGender == 'pria') {
      await _showCustomReasonDialog(prayerName);
      return;
    }

    await showModalBottomSheet(
      context: context,
      backgroundColor: _cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _isEn ? 'Why did you not pray?' : 'Kenapa tidak sholat?',
                style: TextStyle(
                  color: _textColor,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.spa_outlined, color: _tealAccent),
                title: Text(
                  _isEn ? 'Menstruation (Haid)' : 'Haid',
                  style: TextStyle(color: _textColor),
                ),
                subtitle: Text(
                  _isEn
                      ? 'No Qadha required (prayer obligation waived)'
                      : 'Tidak perlu qodho (gugur kewajiban sholat)',
                  style: TextStyle(color: _mutedTextColor, fontSize: 12),
                ),
                onTap: () async {
                  await _saveWithJumatSync(
                    prayerName: prayerName,
                    status: 'TIDAK SHOLAT',
                    time: '',
                    reason: 'Haid',
                    perluQodho: false,
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.edit_note_rounded, color: _goldAccent),
                title: Text(
                  _isEn
                      ? 'Other Reason (Enter Manually)'
                      : 'Alasan Lainnya (Isi Manual)',
                  style: TextStyle(color: _textColor),
                ),
                subtitle: Text(
                  _isEn
                      ? 'Sick, travel, overslept, etc. • Qadha required'
                      : 'Sakit, safar, ketiduran, dll • Wajib qodho sesuai fiqih',
                  style: TextStyle(color: _mutedTextColor, fontSize: 12),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _showCustomReasonDialog(prayerName);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleBatalkan(String prayerName) async {
    await _saveWithJumatSync(
      prayerName: prayerName,
      status: 'PENDING',
      time: '',
      reason: '',
      perluQodho: false,
    );
  }

  Future<void> _showEditProfileDialog() async {
    final controller = TextEditingController(text: _userName);
    String tempGender = _userGender;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: _cardColor,
          title: Text(
            _isEn ? 'Edit Profile' : 'Edit Profil',
            style: TextStyle(color: _textColor),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: controller,
                style: TextStyle(color: _textColor),
                decoration: InputDecoration(
                  labelText: _isEn ? 'Name' : 'Nama',
                  labelStyle: TextStyle(color: _subTextColor),
                  hintText: _isEn ? 'Enter your name' : 'Masukkan nama',
                  hintStyle: TextStyle(color: _mutedTextColor),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _isEn ? 'Gender' : 'Jenis Kelamin',
                style: TextStyle(color: _subTextColor, fontSize: 13),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: Center(child: Text(_isEn ? 'Male' : 'Pria')),
                      selected: tempGender == 'pria',
                      selectedColor: _tealAccent,
                      labelStyle: TextStyle(
                        color: tempGender == 'pria'
                            ? (_isDark ? const Color(0xFF081C14) : Colors.white)
                            : _textColor,
                        fontWeight: FontWeight.bold,
                      ),
                      onSelected: (_) =>
                          setDialogState(() => tempGender = 'pria'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ChoiceChip(
                      label: Center(child: Text(_isEn ? 'Female' : 'Wanita')),
                      selected: tempGender == 'wanita',
                      selectedColor: _tealAccent,
                      labelStyle: TextStyle(
                        color: tempGender == 'wanita'
                            ? (_isDark ? const Color(0xFF081C14) : Colors.white)
                            : _textColor,
                        fontWeight: FontWeight.bold,
                      ),
                      onSelected: (_) =>
                          setDialogState(() => tempGender = 'wanita'),
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                _isEn ? 'Cancel' : 'Batal',
                style: TextStyle(color: _subTextColor),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _tealAccent,
                foregroundColor:
                    _isDark ? const Color(0xFF081C14) : Colors.white,
              ),
              onPressed: () async {
                final newName = controller.text.trim().isEmpty
                    ? 'User'
                    : controller.text.trim();
                final prefs = await SharedPreferences.getInstance();
                await prefs.setString('user_name', newName);
                await prefs.setString('user_gender', tempGender);
                if (!mounted) return;
                setState(() {
                  _userName = newName;
                  _userGender = tempGender;
                });
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text(_isEn ? 'Save' : 'Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDuration(Duration d) {
    final totalMinutes = d.inMinutes < 0 ? 0 : d.inMinutes;
    final hours = totalMinutes ~/ 60;
    final mins = (totalMinutes % 60).toString().padLeft(2, '0');
    return '$hours.$mins';
  }

  List<String> _getPrayerCountdownLines() {
    if (_todayPrayerTimes == null) return ['', ''];
    final now = DateTime.now();
    final p = _todayPrayerTimes!;
    final isTodayMaleFriday =
        _userGender == 'pria' && now.weekday == DateTime.friday;

    final fajr =
        DateTime(now.year, now.month, now.day, p.fajr.hour, p.fajr.minute);
    final sunrise = DateTime(
        now.year, now.month, now.day, p.sunrise.hour, p.sunrise.minute);
    final dhuhr =
        DateTime(now.year, now.month, now.day, p.dhuhr.hour, p.dhuhr.minute);
    final asr =
        DateTime(now.year, now.month, now.day, p.asr.hour, p.asr.minute);
    final maghrib = DateTime(
        now.year, now.month, now.day, p.maghrib.hour, p.maghrib.minute);
    final isha =
        DateTime(now.year, now.month, now.day, p.isha.hour, p.isha.minute);

    if (!now.isBefore(fajr) && now.isBefore(sunrise)) {
      return [
        _isEn ? 'Current prayer\nFajr' : 'Saat ini waktu\nsholat Subuh',
        _isEn
            ? '${_formatDuration(sunrise.difference(now))} until sunrise'
            : '${_formatDuration(sunrise.difference(now))} menuju waktu syuruq',
      ];
    } else if (!now.isBefore(sunrise) && now.isBefore(dhuhr)) {
      return [
        _isEn
            ? 'Duha Time\n(Not obligatory)'
            : 'Waktu Dhuha\n(Bukan waktu wajib)',
        isTodayMaleFriday
            ? (_isEn
                ? '${_formatDuration(dhuhr.difference(now))} until Jumu\'ah'
                : '${_formatDuration(dhuhr.difference(now))} menuju sholat Jum\'at')
            : (_isEn
                ? '${_formatDuration(dhuhr.difference(now))} until Dhuhr'
                : '${_formatDuration(dhuhr.difference(now))} menuju waktu dzuhur'),
      ];
    } else if (!now.isBefore(dhuhr) && now.isBefore(asr)) {
      return [
        isTodayMaleFriday
            ? (_isEn
                ? 'Current prayer\nJumu\'ah / Dhuhr'
                : 'Saat ini waktu\nsholat Jum\'at / Dzuhur')
            : (_isEn
                ? 'Current prayer\nDhuhr'
                : 'Saat ini waktu\nsholat Dzuhur'),
        _isEn
            ? '${_formatDuration(asr.difference(now))} until Asr'
            : '${_formatDuration(asr.difference(now))} menuju waktu ashar',
      ];
    } else if (!now.isBefore(asr) && now.isBefore(maghrib)) {
      return [
        _isEn ? 'Current prayer\nAsr' : 'Saat ini waktu\nsholat Ashar',
        _isEn
            ? '${_formatDuration(maghrib.difference(now))} until Maghrib'
            : '${_formatDuration(maghrib.difference(now))} menuju waktu maghrib',
      ];
    } else if (!now.isBefore(maghrib) && now.isBefore(isha)) {
      return [
        _isEn ? 'Current prayer\nMaghrib' : 'Saat ini waktu\nsholat Maghrib',
        _isEn
            ? '${_formatDuration(isha.difference(now))} until Isha'
            : '${_formatDuration(isha.difference(now))} menuju waktu isya',
      ];
    } else {
      final nextSubuh =
          now.isBefore(fajr) ? fajr : fajr.add(const Duration(days: 1));
      return [
        _isEn ? 'Current prayer\nIsha' : 'Saat ini waktu\nsholat Isya',
        _isEn
            ? '${_formatDuration(nextSubuh.difference(now))} until Fajr'
            : '${_formatDuration(nextSubuh.difference(now))} menuju waktu subuh',
      ];
    }
  }

  Widget _buildHeader() {
    final formattedCity = PrayerService.formatCityDisplayName(_cityName);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.asset('assets/icon/logo.png', width: 34, height: 34),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Atma Kala',
                style: TextStyle(
                  color: _textColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                  height: 1.15,
                ),
              ),
              Text(
                'Prayer Reminder',
                style: TextStyle(
                  color: _subTextColor,
                  fontWeight: FontWeight.w500,
                  fontSize: 9.5,
                  letterSpacing: 0.3,
                  height: 1.2,
                ),
              ),
            ],
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => showModalBottomSheet(
                  context: context,
                  builder: (_) => LocationSelector(
                    onLocationSelected: (n, lat, lon) async {
                      final shortName = PrayerService.formatCityDisplayName(n);
                      await PrayerService.saveLocation(
                          shortName, lat, lon, false);
                      if (!mounted) return;
                      setState(() {
                        _cityName = shortName;
                        _lat = lat;
                        _lon = lon;
                      });
                      await _updatePrayerTimes();
                      await NotifService.scheduleAllDailyPrayers();
                    },
                  ),
                ),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: _cardColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _goldAccent),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        '📍 ',
                        style: TextStyle(fontSize: 12),
                      ),
                      Flexible(
                        child: Text(
                          formattedCity,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: _tealAccent,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Text(
                        ' ▾',
                        style: TextStyle(
                          color: _tealAccent,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileCard() {
    final lines = _getPrayerCountdownLines();
    final initial = _userName.isNotEmpty ? _userName[0].toUpperCase() : 'U';
    final isOnline = _prayerTimes?.isOnlineKemenag ?? false;
    final genderLabel = _userGender == 'pria'
        ? (_isEn ? 'Male' : 'Pria')
        : (_isEn ? 'Female' : 'Wanita');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _goldAccent.withAlpha(_isDark ? 77 : 110)),
        boxShadow: _isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withAlpha(12),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: _tealAccent,
            child: Text(
              initial,
              style: TextStyle(
                color: _isDark ? const Color(0xFF081C14) : Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: GestureDetector(
              onTap: _showEditProfileDialog,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          _userName,
                          style: TextStyle(
                            color: _textColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: _innerSurfaceColor,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: _dividerColor),
                        ),
                        child: Text(
                          genderLabel,
                          style: TextStyle(
                            color: _goldAccent,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(Icons.edit, color: _subTextColor, size: 14),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    isOnline
                        ? 'Kemenag (Online)'
                        : (_isEn
                            ? 'Local Calculation (Offline)'
                            : 'Hisab Lokal (Offline)'),
                    style: TextStyle(
                      color: isOnline ? _tealAccent : _mutedTextColor,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                lines[0],
                textAlign: TextAlign.right,
                style: TextStyle(
                  color: _tealAccent,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                lines[1],
                textAlign: TextAlign.right,
                style: TextStyle(
                  color: _subTextColor,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyCalendar() {
    final startOfWeek =
        _selectedDate.subtract(Duration(days: _selectedDate.weekday % 7));
    final now = DateTime.now();
    final isToday = _selectedDate.year == now.year &&
        _selectedDate.month == now.month &&
        _selectedDate.day == now.day;

    final dayLabels = _isEn
        ? const ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat']
        : const ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab'];
    final dateHeader = isToday
        ? (_isEn
            ? 'Today, ${DateFormat('d MMM').format(_selectedDate)}'
            : 'Hari ini, ${DateFormat('d MMM').format(_selectedDate)}')
        : '${dayLabels[_selectedDate.weekday % 7]}, ${DateFormat('d MMM').format(_selectedDate)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            color: _cardColor,
            borderRadius: BorderRadius.circular(16),
            border: _isDark ? null : Border.all(color: _dividerColor),
          ),
          child: Row(
            children: [
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                onPressed: () {
                  setState(() {
                    _selectedDate =
                        _selectedDate.subtract(const Duration(days: 7));
                  });
                  _updatePrayerTimes();
                },
                icon: Icon(Icons.chevron_left, color: _textColor),
              ),
              Expanded(
                child: Row(
                  children: List.generate(7, (i) {
                    final date = startOfWeek.add(Duration(days: i));
                    final dateOnly = DateTime(date.year, date.month, date.day);
                    final isBeforeInstall =
                        dateOnly.isBefore(_firstInstallDate);
                    final isSelected = date.day == _selectedDate.day &&
                        date.month == _selectedDate.month &&
                        date.year == _selectedDate.year;

                    final selectedTextColor =
                        _isDark ? const Color(0xFF081C14) : Colors.white;
                    final disabledTextColor =
                        _isDark ? Colors.white24 : Colors.black26;

                    return Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: isBeforeInstall
                            ? null
                            : () {
                                setState(() => _selectedDate = date);
                                _updatePrayerTimes();
                              },
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? _tealAccent
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                dayLabels[i],
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isBeforeInstall
                                      ? disabledTextColor
                                      : (isSelected
                                          ? selectedTextColor
                                          : _subTextColor),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${date.day}',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: isBeforeInstall
                                      ? disabledTextColor
                                      : (isSelected
                                          ? selectedTextColor
                                          : _textColor),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                onPressed: () {
                  setState(() {
                    _selectedDate = _selectedDate.add(const Duration(days: 7));
                  });
                  _updatePrayerTimes();
                },
                icon: Icon(Icons.chevron_right, color: _textColor),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          dateHeader,
          style: TextStyle(
            color: _textColor,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ],
    );
  }

  Widget _buildPrayerCard(String title, DateTime time, DateTime endTime) {
    final statusData = _prayerStatuses[title] ??
        {'status': 'PENDING', 'time': '', 'reason': '', 'perlu_qodho': false};
    String status = (statusData['status'] ?? 'PENDING').toString();
    final savedTime = (statusData['time'] ?? '').toString();
    final reason = (statusData['reason'] ?? '').toString();
    final bool perluQodho = (statusData['perlu_qodho'] as bool?) ?? false;
    final notifType = _notifTypes[title] ?? 'adzan';

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selected = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
    );

    if (status == 'PENDING') {
      if (selected.isBefore(today) ||
          (selected.isAtSameMomentAs(today) && now.isAfter(endTime))) {
        status = 'TERLEWAT';
      }
    }

    final isJumat = title == "Jum'at";
    final isTerlewat = status == 'TERLEWAT';
    final isTerqodho = status == 'TERQODHO';
    final isConfirmed = status == 'DILAKSANAKAN' ||
        isTerqodho ||
        status == 'TIDAK SHOLAT';

    String badgeLabel;
    if (isTerqodho || status == 'DILAKSANAKAN') {
      badgeLabel = _isEn ? 'COMPLETED' : 'DILAKSANAKAN';
    } else if (status == 'PENDING') {
      badgeLabel = 'PENDING';
    } else if (status == 'TIDAK SHOLAT') {
      if (isJumat) {
        badgeLabel = _isEn ? 'MISSED JUMU\'AH' : "TIDAK SHOLAT JUM'AT";
      } else {
        badgeLabel = _isEn ? 'NOT PRAYED' : 'TIDAK SHOLAT';
      }
    } else {
      badgeLabel = _isEn ? 'MISSED' : 'TERLEWAT';
    }

    Color badgeBg;
    Color badgeText = _isDark ? const Color(0xFF081C14) : Colors.white;
    if (status == 'DILAKSANAKAN' || status == 'PENDING' || isTerqodho) {
      badgeBg = _tealAccent;
    } else if (status == 'TIDAK SHOLAT') {
      badgeBg = _goldAccent;
      badgeText = const Color(0xFF081C14);
    } else {
      badgeBg = const Color(0xFFE53935);
      badgeText = Colors.white;
    }

    String infoText;
    if (status == 'DILAKSANAKAN') {
      if (title == 'Dzuhur' && reason == "Melaksanakan Sholat Jum'at") {
        infoText = _isEn
            ? 'Performed at $savedTime • Performed Jumu\'ah Prayer'
            : "Dilaksanakan pukul $savedTime • Melaksanakan Sholat Jum'at";
      } else {
        infoText = _isEn
            ? 'Performed at $savedTime'
            : 'Dilaksanakan pukul $savedTime';
      }
    } else if (isTerqodho) {
      if (_isEn) {
        final enTime = savedTime.replaceAll(' pukul ', ' at ');
        infoText = enTime.contains(' at ')
            ? 'Made up on $enTime'
            : 'Made up at $enTime';
      } else {
        infoText = savedTime.contains('pukul')
            ? 'Terqodho pada $savedTime'
            : 'Terqodho pukul $savedTime';
      }
    } else if (status == 'TIDAK SHOLAT') {
      if (isJumat) {
        infoText = _isEn
            ? 'Missed Jumu\'ah ($reason • Must perform Dhuhr prayer)'
            : "Tidak Sholat Jum'at ($reason • Wajib melaksanakan Sholat Dzuhur)";
      } else if (!perluQodho) {
        infoText = _isEn
            ? 'Not prayed ($reason • No Qadha required)'
            : 'Tidak sholat ($reason • Tidak perlu qodho)';
      } else {
        infoText = _isEn
            ? 'Not prayed ($reason • Qadha required)'
            : 'Tidak sholat ($reason • Wajib qodho)';
      }
    } else {
      infoText = _isEn
          ? 'Time limit: ${DateFormat('HH.mm').format(endTime)}'
          : 'Batas waktu: ${DateFormat('HH.mm').format(endTime)}';
    }

    final lateColor =
        _isDark ? const Color(0xFFFF8A80) : const Color(0xFFC62828);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isJumat ? _goldAccent.withAlpha(140) : _dividerColor,
        ),
        boxShadow: _isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withAlpha(12),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _innerSurfaceColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isJumat ? Icons.mosque_rounded : Icons.access_time,
                  color: isJumat ? _goldAccent : _tealAccent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _localizedPrayerTitle(title),
                      style: TextStyle(
                        color: _textColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${DateFormat('HH.mm').format(time)} • ${_getNotifLabel(notifType)}',
                      style: TextStyle(color: _subTextColor, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  badgeLabel,
                  style: TextStyle(
                    fontSize: 10,
                    color: badgeText,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            infoText,
            style: TextStyle(
              color: isTerlewat
                  ? lateColor
                  : (isTerqodho ? _goldAccent : _tealAccent),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          Divider(color: _dividerColor, height: 22),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      side: BorderSide(
                        color: isConfirmed
                            ? const Color(0xFFE57373)
                            : _tealAccent,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      if (isConfirmed) {
                        _handleBatalkan(title);
                      } else {
                        _handleSudah(title, time, endTime, isTerlewat);
                      }
                    },
                    child: Text(
                      isConfirmed
                          ? (_isEn ? '↶ Undo' : '↶ Batalkan')
                          : (_isEn ? '✓ Done' : '✓ Sudah'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isConfirmed
                            ? const Color(0xFFD32F2F)
                            : _tealAccent,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      side: BorderSide(color: _goldAccent),
                      backgroundColor: isTerqodho
                          ? _goldAccent.withAlpha(35)
                          : Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed:
                        isTerqodho ? null : () => _handleTidakSholat(title),
                    child: Text(
                      isTerqodho
                          ? (_isEn ? '✓ Made Up' : '✓ Terqodho')
                          : (_isEn ? '✕ Not\nPrayed' : '✕ Tidak\nSholat'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _goldAccent,
                        fontSize: 11,
                        height: 1.15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      side: BorderSide(color: _tealAccent),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => _showNotifSettingSheet(title),
                    child: Text(
                      _isEn ? '🕒 Alert' : '🕒 Setting',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _tealAccent,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                children: [
                  _buildProfileCard(),
                  const SizedBox(height: 16),
                  _buildWeeklyCalendar(),
                  const SizedBox(height: 14),
                  if (_prayerTimes != null) ...[
                    _buildPrayerCard(
                      'Subuh',
                      _prayerTimes!.fajr,
                      _getEndTimeForPrayer('Subuh', _prayerTimes!),
                    ),
                    if (_isMaleFriday)
                      _buildPrayerCard(
                        "Jum'at",
                        _prayerTimes!.dhuhr,
                        _getEndTimeForPrayer("Jum'at", _prayerTimes!),
                      ),
                    _buildPrayerCard(
                      'Dzuhur',
                      _prayerTimes!.dhuhr,
                      _getEndTimeForPrayer('Dzuhur', _prayerTimes!),
                    ),
                    _buildPrayerCard(
                      'Ashar',
                      _prayerTimes!.asr,
                      _getEndTimeForPrayer('Ashar', _prayerTimes!),
                    ),
                    _buildPrayerCard(
                      'Maghrib',
                      _prayerTimes!.maghrib,
                      _getEndTimeForPrayer('Maghrib', _prayerTimes!),
                    ),
                    _buildPrayerCard(
                      'Isya',
                      _prayerTimes!.isha,
                      _getEndTimeForPrayer('Isya', _prayerTimes!),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}