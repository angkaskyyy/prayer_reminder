import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:prayer_reminder/main.dart';
import '../theme/app_theme.dart';
import 'about_screen.dart';
import '../services/drive_backup_service.dart';

class SettingsTab extends StatefulWidget {
  final bool isDark;
  final ValueChanged<bool> onThemeChanged;
  final String language;
  final ValueChanged<String> onLanguageChanged;

  const SettingsTab({
    super.key,
    required this.isDark,
    required this.onThemeChanged,
    required this.language,
    required this.onLanguageChanged,
  });

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  String _userName = 'User';
  String _userGender = 'pria';

  @override
  void initState() {
    super.initState();
    _loadProfile();
    DriveBackupService.instance.signInSilently();
  }

  Future<void> _loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _userName = prefs.getString('user_name') ?? 'User';
      _userGender = prefs.getString('user_gender') ?? 'pria';
    });
  }

  Future<void> _applyRestoredPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final isLight = prefs.getBool('app_theme_is_light') ?? false;
    final restoredLang = prefs.getString('app_lang') ?? 'id';

    await setAppTheme(isLight);
    await setAppLanguage(restoredLang);
    AppController.setDark(!isLight);
    AppController.setLanguage(restoredLang);
    widget.onThemeChanged(!isLight);
    widget.onLanguageChanged(restoredLang);

    await _loadProfile();
  }

  Future<void> _showProfileBottomSheet(
      BuildContext context, bool isDark, bool isEn) async {
    final nameController = TextEditingController(text: _userName);
    String selectedGender = _userGender;

    final sheetBg = isDark ? const Color(0xFF102D21) : Colors.white;
    final fieldBg = isDark ? const Color(0xFF081C14) : const Color(0xFFF3F7F5);
    final textColor = isDark ? Colors.white : const Color(0xFF081C14);
    final subTextColor = isDark ? Colors.white70 : Colors.black54;
    final accentColor =
        isDark ? const Color(0xFF4FD1C5) : const Color(0xFF0F766E);

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isEn ? 'User Profile' : 'Profil Pengguna',
                style: TextStyle(
                  color: textColor,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: nameController,
                style: TextStyle(color: textColor),
                decoration: InputDecoration(
                  labelText: isEn ? 'Display Name' : 'Nama Panggilan',
                  labelStyle: TextStyle(color: subTextColor),
                  filled: true,
                  fillColor: fieldBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                isEn ? 'Gender' : 'Jenis Kelamin',
                style: TextStyle(color: subTextColor, fontSize: 13),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: Center(child: Text(isEn ? 'Male' : 'Pria')),
                      selected: selectedGender == 'pria',
                      selectedColor: accentColor,
                      labelStyle: TextStyle(
                        color: selectedGender == 'pria'
                            ? (isDark ? const Color(0xFF081C14) : Colors.white)
                            : textColor,
                        fontWeight: FontWeight.bold,
                      ),
                      onSelected: (_) =>
                          setSheetState(() => selectedGender = 'pria'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ChoiceChip(
                      label: Center(child: Text(isEn ? 'Female' : 'Wanita')),
                      selected: selectedGender == 'wanita',
                      selectedColor: accentColor,
                      labelStyle: TextStyle(
                        color: selectedGender == 'wanita'
                            ? (isDark ? const Color(0xFF081C14) : Colors.white)
                            : textColor,
                        fontWeight: FontWeight.bold,
                      ),
                      onSelected: (_) =>
                          setSheetState(() => selectedGender = 'wanita'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: accentColor,
                  foregroundColor:
                      isDark ? const Color(0xFF081C14) : Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () async {
                  final newName = nameController.text.trim().isEmpty
                      ? 'User'
                      : nameController.text.trim();
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setString('user_name', newName);
                  await prefs.setString('user_gender', selectedGender);
                  if (!mounted) return;
                  setState(() {
                    _userName = newName;
                    _userGender = selectedGender;
                  });
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: Text(
                  isEn ? 'Save Profile' : 'Simpan Profil',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showLanguageBottomSheet(BuildContext context, String currentLang) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Indonesia'),
              trailing: currentLang == 'id'
                  ? const Icon(Icons.check_circle, color: Color(0xFF4FD1C5))
                  : null,
              onTap: () async {
                await setAppLanguage('id');
                widget.onLanguageChanged('id');
                if (ctx.mounted) Navigator.pop(ctx);
              },
            ),
            ListTile(
              title: const Text('English'),
              trailing: currentLang == 'en'
                  ? const Icon(Icons.check_circle, color: Color(0xFF4FD1C5))
                  : null,
              onTap: () async {
                await setAppLanguage('en');
                widget.onLanguageChanged('en');
                if (ctx.mounted) Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showThemeBottomSheet(
      BuildContext context, bool currentIsDark, bool isEn) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.light_mode_rounded),
              title: Text(isEn ? 'Light' : 'Terang'),
              trailing: !currentIsDark
                  ? const Icon(Icons.check_circle, color: Color(0xFF0F766E))
                  : null,
              onTap: () async {
                await setAppTheme(true);
                widget.onThemeChanged(false);
                if (ctx.mounted) Navigator.pop(ctx);
              },
            ),
            ListTile(
              leading: const Icon(Icons.dark_mode_rounded),
              title: Text(isEn ? 'Dark' : 'Gelap'),
              trailing: currentIsDark
                  ? const Icon(Icons.check_circle, color: Color(0xFF4FD1C5))
                  : null,
              onTap: () async {
                await setAppTheme(false);
                widget.onThemeChanged(true);
                if (ctx.mounted) Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showDriveBackupBottomSheet(BuildContext context, bool isEn) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => AnimatedBuilder(
        animation: DriveBackupService.instance,
        builder: (sheetContext, _) {
          final driveService = DriveBackupService.instance;
          final user = driveService.currentUser;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    isEn ? 'Google Drive Backup' : 'Cadangan Google Drive',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  if (user != null) ...[
                    Text(isEn
                        ? 'Signed in as: ${user.email}'
                        : 'Masuk sebagai: ${user.email}'),
                    if (driveService.lastBackupTime != null)
                      Text(
                          '${isEn ? 'Last activity' : 'Aktivitas terakhir'}: ${driveService.lastBackupTime}'),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: driveService.isLoading
                          ? null
                          : () async {
                              try {
                                await driveService.backupData();
                                if (sheetContext.mounted) {
                                  Navigator.pop(sheetContext);
                                }
                                if (mounted) {
                                  ScaffoldMessenger.of(this.context)
                                      .showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        isEn
                                            ? 'Backup successful!'
                                            : 'Cadangan berhasil!',
                                      ),
                                    ),
                                  );
                                }
                              } catch (e) {
                                if (mounted) {
                                  ScaffoldMessenger.of(this.context)
                                      .showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        isEn
                                            ? 'Backup failed: $e'
                                            : 'Gagal mencadangkan: $e',
                                      ),
                                    ),
                                  );
                                }
                              }
                            },
                      icon: const Icon(Icons.cloud_upload_rounded),
                      label: Text(isEn ? 'Backup Now' : 'Cadangkan Sekarang'),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: driveService.isLoading
                          ? null
                          : () async {
                              try {
                                await driveService.restoreData();
                                await _applyRestoredPreferences();
                                if (sheetContext.mounted) {
                                  Navigator.pop(sheetContext);
                                }
                                if (mounted) {
                                  ScaffoldMessenger.of(this.context)
                                      .showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        isEn
                                            ? 'Restore successful! Restart app if schedule tabs need refresh.'
                                            : 'Pemulihan berhasil! Buka ulang aplikasi bila jadwal belum berubah.',
                                      ),
                                    ),
                                  );
                                }
                              } catch (e) {
                                if (mounted) {
                                  ScaffoldMessenger.of(this.context)
                                      .showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        isEn
                                            ? 'Restore failed: $e'
                                            : 'Gagal memulihkan: $e',
                                      ),
                                    ),
                                  );
                                }
                              }
                            },
                      icon: const Icon(Icons.cloud_download_rounded),
                      label: Text(isEn ? 'Restore Data' : 'Pulihkan Data'),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: driveService.isLoading
                          ? null
                          : () => driveService.signOut(),
                      child: Text(isEn ? 'Sign Out' : 'Keluar'),
                    ),
                  ] else ...[
                    Text(isEn
                        ? 'Not connected to Google Drive'
                        : 'Belum terhubung ke Google Drive'),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: driveService.isLoading
                          ? null
                          : () async {
                              try {
                                await driveService.signIn();
                              } catch (e) {
                                if (mounted) {
                                  ScaffoldMessenger.of(this.context)
                                      .showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        isEn
                                            ? 'Sign in failed: $e'
                                            : 'Gagal masuk Google: $e',
                                      ),
                                    ),
                                  );
                                }
                              }
                            },
                      icon: const Icon(Icons.login_rounded),
                      label: Text(isEn
                          ? 'Sign in with Google'
                          : 'Masuk dengan Google'),
                    ),
                  ],
                  if (driveService.isLoading) ...[
                    const SizedBox(height: 16),
                    const Center(child: CircularProgressIndicator()),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: appThemeNotifier,
      builder: (context, themeMode, _) {
        return ValueListenableBuilder<String>(
          valueListenable: appLangNotifier,
          builder: (context, lang, _) {
            final isDark = themeMode == ThemeMode.dark;
            final isEn = lang == 'en';
            final genderLabel = _userGender == 'pria'
                ? (isEn ? 'Male' : 'Pria')
                : (isEn ? 'Female' : 'Wanita');

            return SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.only(top: 12.0),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          isEn ? 'Settings' : 'Pengaturan',
                          style: const TextStyle(
                              fontSize: 22, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.all(20),
                        children: [
                          _buildMenuCard(
                            context,
                            isDark: isDark,
                            icon: Icons.person_outline_rounded,
                            title: isEn ? 'User Profile' : 'Profil Pengguna',
                            subtitle: '$_userName • $genderLabel',
                            onTap: () =>
                                _showProfileBottomSheet(context, isDark, isEn),
                          ),
                          _buildMenuCard(
                            context,
                            isDark: isDark,
                            icon: isDark
                                ? Icons.dark_mode_rounded
                                : Icons.light_mode_rounded,
                            title:
                                isEn ? 'Appearance Theme' : 'Tema Tampilan',
                            subtitle: isDark
                                ? (isEn ? 'Dark' : 'Gelap')
                                : (isEn ? 'Light' : 'Terang'),
                            onTap: () =>
                                _showThemeBottomSheet(context, isDark, isEn),
                          ),
                          _buildMenuCard(
                            context,
                            isDark: isDark,
                            icon: Icons.language_rounded,
                            title: isEn ? 'Language' : 'Bahasa',
                            subtitle: isEn ? 'English' : 'Indonesia',
                            onTap: () =>
                                _showLanguageBottomSheet(context, lang),
                          ),
                          _buildMenuCard(
                            context,
                            isDark: isDark,
                            icon: Icons.cloud_sync_rounded,
                            title: isEn
                                ? 'Cloud Backup (Drive)'
                                : 'Cadangan Cloud (Drive)',
                            subtitle: isEn
                                ? 'Backup and restore data'
                                : 'Cadangkan dan pulihkan data',
                            onTap: () =>
                                _showDriveBackupBottomSheet(context, isEn),
                          ),
                          _buildMenuCard(
                            context,
                            isDark: isDark,
                            icon: Icons.info_outline_rounded,
                            title: isEn ? 'About App' : 'Tentang Aplikasi',
                            subtitle: 'Prayer Reminder • v0.1.beta1',
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => AboutScreen(
                                  isDark: isDark,
                                  language: lang,
                                ),
                              ),
                            ),
                          ),
                        ],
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

  Widget _buildMenuCard(
    BuildContext context, {
    required bool isDark,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isDark
              ? const Color(0xFFD4AF37).withAlpha(55)
              : const Color(0xFF0F766E).withAlpha(45),
        ),
      ),
      child: ListTile(
        leading: Icon(
          icon,
          color: isDark ? const Color(0xFF4FD1C5) : const Color(0xFF0F766E),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}