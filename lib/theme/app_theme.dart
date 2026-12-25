import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppController {
  static final ValueNotifier<bool> isDark = ValueNotifier<bool>(true);
  static final ValueNotifier<String> language = ValueNotifier<String>('id');
  static final ValueNotifier<String> userName =
      ValueNotifier<String>('Pengguna Medical Reminder');

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    isDark.value = prefs.getBool('is_dark') ?? true;
    language.value = prefs.getString('language') ?? 'id';
    userName.value =
        prefs.getString('user_name') ?? 'Pengguna Medical Reminder';
  }

  static Future<void> setDark(bool value) async {
    isDark.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_dark', value);
  }

  static Future<void> setLanguage(String value) async {
    language.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language', value);
  }

  static Future<void> setUserName(String value) async {
    final clean = value.trim().isEmpty ? 'Pengguna Medical Reminder' : value.trim();
    userName.value = clean;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_name', clean);
  }
}

class LiquidGlassCard extends StatelessWidget {
  final Widget child;
  final bool isDark;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  const LiquidGlassCard({
    super.key,
    required this.child,
    required this.isDark,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 20,
  });

  @override
  Widget build(BuildContext context) {
    final fillColor = isDark
        ? const Color(0xFF1E293B).withValues(alpha: 0.72)
        : Colors.white.withValues(alpha: 0.88);
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : const Color(0xFFCBD5E1).withValues(alpha: 0.75);

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: fillColor,
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(color: borderColor, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.06),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}
