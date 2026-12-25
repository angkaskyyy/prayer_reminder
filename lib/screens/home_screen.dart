import 'package:flutter/material.dart';
import 'package:prayer_reminder/main.dart';
import '../theme/app_theme.dart';

import 'home_tab.dart';
import 'ramadhan_tab.dart';
import 'qadha_tab.dart';
import 'settings_tab.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Sinkronkan AppController awal dengan nilai tersimpan di main.dart
    AppController.setDark(appThemeNotifier.value == ThemeMode.dark);
    AppController.setLanguage(appLangNotifier.value);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {}

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: appThemeNotifier,
      builder: (context, themeMode, _) {
        return ValueListenableBuilder<String>(
          valueListenable: appLangNotifier,
          builder: (context, language, _) {
            final isDark = themeMode == ThemeMode.dark;

            final bgGradient = isDark
                ? const [Color(0xFF081C14), Color(0xFF0B251B)]
                : const [Color(0xFFF3F7F5), Color(0xFFE6F0EC)];

            final navBg = isDark
                ? const Color(0xFF102D21).withAlpha(245)
                : Colors.white.withAlpha(248);

            final navBorder = isDark
                ? const Color(0xFFD4AF37).withAlpha(110)
                : const Color(0xFF0F766E).withAlpha(90);

            final activeIconColor =
                isDark ? const Color(0xFF4FD1C5) : const Color(0xFF0F766E);

            final inactiveIconColor =
                isDark ? Colors.white54 : const Color(0xFF081C14).withAlpha(110);

            return Scaffold(
              backgroundColor:
                  isDark ? const Color(0xFF081C14) : const Color(0xFFF3F7F5),
              body: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: bgGradient,
                  ),
                ),
                child: Stack(
                  children: [
                    IndexedStack(
                      index: _currentIndex,
                      children: [
                        const HomeTab(),
                        const RamadhanTab(),
                        QadhaTab(
                          isDark: isDark,
                          language: language,
                        ),
                        SettingsTab(
                          isDark: isDark,
                          onThemeChanged: (val) async {
                            await setAppTheme(!val);
                            AppController.setDark(val);
                          },
                          language: language,
                          onLanguageChanged: (val) async {
                            await setAppLanguage(val);
                            AppController.setLanguage(val);
                          },
                        ),
                      ],
                    ),

                    // Floating Pill Bottom Navigation Bar (4 ikon sejajar)
                    Positioned(
                      left: 20,
                      right: 20,
                      bottom: 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: navBg,
                          borderRadius: BorderRadius.circular(40),
                          border: Border.all(
                            color: navBorder,
                            width: 1.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withAlpha(isDark ? 115 : 30),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            IconButton(
                              onPressed: () =>
                                  setState(() => _currentIndex = 0),
                              icon: Icon(
                                Icons.home_rounded,
                                size: 28,
                                color: _currentIndex == 0
                                    ? activeIconColor
                                    : inactiveIconColor,
                              ),
                            ),
                            IconButton(
                              onPressed: () =>
                                  setState(() => _currentIndex = 1),
                              icon: Icon(
                                Icons.nightlight_round,
                                size: 28,
                                color: _currentIndex == 1
                                    ? activeIconColor
                                    : inactiveIconColor,
                              ),
                            ),
                            IconButton(
                              onPressed: () =>
                                  setState(() => _currentIndex = 2),
                              icon: Icon(
                                Icons.mosque_rounded,
                                size: 28,
                                color: _currentIndex == 2
                                    ? activeIconColor
                                    : inactiveIconColor,
                              ),
                            ),
                            IconButton(
                              onPressed: () =>
                                  setState(() => _currentIndex = 3),
                              icon: Icon(
                                Icons.settings_rounded,
                                size: 28,
                                color: _currentIndex == 3
                                    ? activeIconColor
                                    : inactiveIconColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}