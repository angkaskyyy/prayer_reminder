import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class AboutScreen extends StatelessWidget {
  final bool isDark;
  final String language;

  const AboutScreen({
    super.key,
    required this.isDark,
    required this.language,
  });

  @override
  Widget build(BuildContext context) {
    final isEn = language == 'en';
    final bgColor = isDark ? const Color(0xFF081C14) : const Color(0xFFF3F7F5);
    final cardColor = isDark ? const Color(0xFF102D21) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF081C14);
    final secondaryColor = isDark ? Colors.white70 : Colors.black54;
    final accentColor =
        isDark ? const Color(0xFF4FD1C5) : const Color(0xFF0F766E);
    final borderColor = isDark
        ? const Color(0xFFD4AF37).withAlpha(80)
        : const Color(0xFF0F766E).withAlpha(60);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: cardColor,
        foregroundColor: textColor,
        elevation: 0,
        title: Text(
          isEn ? 'About Prayer Reminder' : 'Tentang Prayer Reminder',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            const SizedBox(height: 20),
            Center(
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: borderColor, width: 1.5),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child:
                      Image.asset('assets/icon/logo.png', width: 96, height: 96),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Prayer Reminder',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: textColor,
              ),
            ),
            const SizedBox(height: 8),
            Text('Version 0.1.beta1', style: TextStyle(color: secondaryColor)),
            Text('Build 1', style: TextStyle(color: secondaryColor)),
            const SizedBox(height: 16),
            Text(
              '2026 Will Be Sky Project by Atma Anantara',
              style: TextStyle(color: secondaryColor),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            Container(
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor),
              ),
              child: ListTile(
                leading: Icon(Icons.update_rounded, color: accentColor),
                title: Text(
                  isEn ? 'Check for updates' : 'Periksa pembaruan',
                  style: TextStyle(
                    color: textColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                trailing: Icon(Icons.open_in_new_rounded, color: accentColor),
                onTap: () async {
                  final url = Uri.parse(
                    'https://github.com/angkaskyyy/prayer_reminder/releases',
                  );
                  if (await canLaunchUrl(url)) {
                    await launchUrl(url, mode: LaunchMode.externalApplication);
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}