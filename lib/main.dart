import 'dart:async';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:prayer_reminder/services/notif_service.dart';
import 'package:prayer_reminder/screens/home_screen.dart';

/// Controller global untuk Tema (Terang / Gelap) dan Bahasa (id / en)
final ValueNotifier<ThemeMode> appThemeNotifier =
    ValueNotifier<ThemeMode>(ThemeMode.dark);
final ValueNotifier<String> appLangNotifier = ValueNotifier<String>('id');

Future<void> setAppTheme(bool isLight) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setBool('is_light_mode', isLight);
  await prefs.setString('theme_mode', isLight ? 'light' : 'dark');
  appThemeNotifier.value = isLight ? ThemeMode.light : ThemeMode.dark;
}

Future<void> setAppLanguage(String langCode) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString('app_language', langCode);
  await prefs.setString('language', langCode);
  appLangNotifier.value = langCode;
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();

  // Muat preferensi tema tersimpan
  final savedThemeStr = prefs.getString('theme_mode');
  final bool isLight = savedThemeStr != null
      ? savedThemeStr == 'light'
      : (prefs.getBool('is_light_mode') ?? false);
  appThemeNotifier.value = isLight ? ThemeMode.light : ThemeMode.dark;

  // Muat preferensi bahasa tersimpan ('id' atau 'en')
  final savedLang =
      prefs.getString('app_language') ?? prefs.getString('language') ?? 'id';
  appLangNotifier.value = savedLang == 'en' ? 'en' : 'id';

  runApp(const PrayerReminderApp());
  unawaited(_initBackgroundServices());
}

Future<void> _initBackgroundServices() async {
  try {
    await NotifService.init();
    await [
      Permission.notification,
      Permission.scheduleExactAlarm,
    ].request();
    await NotifService.scheduleAllDailyPrayers();
  } catch (e) {
    debugPrint('Background init error: $e');
  }
}

class PrayerReminderApp extends StatelessWidget {
  const PrayerReminderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: appThemeNotifier,
      builder: (context, currentThemeMode, _) {
        return ValueListenableBuilder<String>(
          valueListenable: appLangNotifier,
          builder: (context, currentLang, _) {
            return MaterialApp(
              title: 'Prayer Reminder',
              debugShowCheckedModeBanner: false,
              themeMode: currentThemeMode,
              theme: ThemeData.light().copyWith(
                scaffoldBackgroundColor: const Color(0xFFF3F7F5),
                appBarTheme: const AppBarTheme(
                  backgroundColor: Color(0xFFE6F0EC),
                  foregroundColor: Color(0xFF081C14),
                  elevation: 0,
                ),
                cardColor: Colors.white,
                bottomSheetTheme: const BottomSheetThemeData(
                  backgroundColor: Colors.white,
                ),
                dialogTheme: const DialogThemeData(
                  backgroundColor: Colors.white,
                ),
                colorScheme: const ColorScheme.light(
                  primary: Color(0xFF0F766E),
                  secondary: Color(0xFFB48A1E),
                  surface: Colors.white,
                  onSurface: Color(0xFF081C14),
                ),
              ),
              darkTheme: ThemeData.dark().copyWith(
                scaffoldBackgroundColor: const Color(0xFF081C14),
                appBarTheme: const AppBarTheme(
                  backgroundColor: Color(0xFF102D21),
                  foregroundColor: Colors.white,
                  elevation: 0,
                ),
                cardColor: const Color(0xFF102D21),
                bottomSheetTheme: const BottomSheetThemeData(
                  backgroundColor: Color(0xFF102D21),
                ),
                dialogTheme: const DialogThemeData(
                  backgroundColor: Color(0xFF102D21),
                ),
                colorScheme: const ColorScheme.dark(
                  primary: Color(0xFF4FD1C5),
                  secondary: Color(0xFFD4AF37),
                  surface: Color(0xFF102D21),
                  onSurface: Colors.white,
                ),
              ),
              home: const HomeScreen(),
            );
          },
        );
      },
    );
  }
}