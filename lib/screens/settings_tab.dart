import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:prayer_reminder/main.dart';
import '../theme/app_theme.dart';
import 'about_screen.dart';
import '../services/drive_backup_service.dart';

enum _SunnahCategory { prayer, rawatib, dhikr, fasting }

class _SunnahOption {
  final String id;
  final String idLabel;
  final String enLabel;
  final _SunnahCategory category;

  const _SunnahOption(
    this.id,
    this.idLabel,
    this.enLabel,
    this.category,
  );
}

class SettingsTab extends StatefulWidget {
  final bool isDark;
  final ValueChanged<bool> onThemeChanged;
  final String language;
  final ValueChanged<String> onLanguageChanged;
  final VoidCallback? onProfileSaved;

  const SettingsTab({
    super.key,
    required this.isDark,
    required this.onThemeChanged,
    required this.language,
    required this.onLanguageChanged,
    this.onProfileSaved,
  });

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  static const List<_SunnahOption> _sunnahOptions = [
    // Sholat Sunnah Umum
    _SunnahOption(
      'dhuha',
      'Sholat Dhuha',
      'Dhuha Prayer',
      _SunnahCategory.prayer,
    ),
    _SunnahOption(
      'tahajud',
      'Sholat Tahajud',
      'Tahajud Prayer',
      _SunnahCategory.prayer,
    ),
    _SunnahOption(
      'witir',
      'Sholat Witir',
      'Witr Prayer',
      _SunnahCategory.prayer,
    ),
    _SunnahOption(
      'sholat_taubat',
      'Sholat Taubat',
      'Taubah Prayer',
      _SunnahCategory.prayer,
    ),

    // Sholat Rawatib (Terpisah Per Waktu)
    _SunnahOption(
      'rawatib_subuh_qabliyah',
      'Qabliyah Subuh (2)',
      'Fajr Qabliyah (2)',
      _SunnahCategory.rawatib,
    ),
    _SunnahOption(
      'rawatib_dzuhur_qabliyah',
      'Qabliyah Dzuhur (4)',
      'Dhuhr Qabliyah (4)',
      _SunnahCategory.rawatib,
    ),
    _SunnahOption(
      'rawatib_dzuhur_badiyah',
      "Ba'diyah Dzuhur (4)",
      "Dhuhr Ba'diyah (4)",
      _SunnahCategory.rawatib,
    ),
    _SunnahOption(
      'rawatib_ashar_qabliyah',
      'Qabliyah Ashar (4)',
      'Asr Qabliyah (4)',
      _SunnahCategory.rawatib,
    ),
    _SunnahOption(
      'rawatib_maghrib_qabliyah',
      'Qabliyah Maghrib (2)',
      'Maghrib Qabliyah (2)',
      _SunnahCategory.rawatib,
    ),
    _SunnahOption(
      'rawatib_maghrib_badiyah',
      "Ba'diyah Maghrib (2)",
      "Maghrib Ba'diyah (2)",
      _SunnahCategory.rawatib,
    ),
    _SunnahOption(
      'rawatib_isya_qabliyah',
      'Qabliyah Isya (2)',
      'Isha Qabliyah (2)',
      _SunnahCategory.rawatib,
    ),
    _SunnahOption(
      'rawatib_isya_badiyah',
      "Ba'diyah Isya (2)",
      "Isha Ba'diyah (2)",
      _SunnahCategory.rawatib,
    ),

    // Dzikir & Amalan
    _SunnahOption(
      'dzikir_pagi',
      'Dzikir Pagi',
      'Morning Dhikr',
      _SunnahCategory.dhikr,
    ),
    _SunnahOption(
      'dzikir_petang',
      'Dzikir Petang',
      'Evening Dhikr',
      _SunnahCategory.dhikr,
    ),
    _SunnahOption(
      'shalawat',
      'Shalawat',
      'Salawat',
      _SunnahCategory.dhikr,
    ),
    _SunnahOption(
      'sedekah_harian',
      'Sedekah Harian',
      'Daily Charity',
      _SunnahCategory.dhikr,
    ),

    // Puasa Sunnah
    _SunnahOption(
      'puasa_senin_kamis',
      'Puasa Senin-Kamis',
      'Mon-Thu Fasting',
      _SunnahCategory.fasting,
    ),
    _SunnahOption(
      'puasa_ayyamul_bidh',
      'Ayyamul Bidh',
      'Ayyamul Bidh',
      _SunnahCategory.fasting,
    ),
    _SunnahOption(
      'puasa_daud',
      'Puasa Daud',
      'David Fasting',
      _SunnahCategory.fasting,
    ),
    _SunnahOption(
      'puasa_asyura',
      'Puasa Asyura',
      'Ashura Fasting',
      _SunnahCategory.fasting,
    ),
    _SunnahOption(
      'puasa_arafah',
      'Puasa Arafah',
      'Arafah Fasting',
      _SunnahCategory.fasting,
    ),
    _SunnahOption(
      'puasa_syawal',
      'Puasa Syawal (6h)',
      'Shawwal Fasting (6d)',
      _SunnahCategory.fasting,
    ),
    _SunnahOption(
      'puasa_syaban',
      "Nisfu Sya'ban (1h)",
      "Nisfu Sha'ban (1d)",
      _SunnahCategory.fasting,
    ),
  ];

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
    widget.onProfileSaved?.call();
  }

  Set<String> _migrateLegacyRawatib(List<String> storedIds) {
    final result = storedIds.toSet();
    if (result.remove('rawatib_qabliyah')) {
      result.addAll(const [
        'rawatib_subuh_qabliyah',
        'rawatib_dzuhur_qabliyah',
        'rawatib_ashar_qabliyah',
        'rawatib_maghrib_qabliyah',
        'rawatib_isya_qabliyah',
      ]);
    }
    if (result.remove('rawatib_badiyah')) {
      result.addAll(const [
        'rawatib_dzuhur_badiyah',
        'rawatib_maghrib_badiyah',
        'rawatib_isya_badiyah',
      ]);
    }
    return result;
  }

  Widget _buildSunnahCategorySection({
    required _SunnahCategory category,
    required String title,
    required String? note,
    required Set<String> sunnahIds,
    required bool isDark,
    required bool isEn,
    required Color cardBg,
    required Color textColor,
    required Color subTextColor,
    required Color accentColor,
    required Color goldColor,
    required void Function(void Function()) setSheetState,
  }) {
    final items =
        _sunnahOptions.where((opt) => opt.category == category).toList();
    final selectedCount =
        items.where((opt) => sunnahIds.contains(opt.id)).length;

    final rows = <Widget>[];
    for (int i = 0; i < items.length; i += 2) {
      final left = items[i];
      final right = i + 1 < items.length ? items[i + 1] : null;
      rows.add(
        Row(
          children: [
            Expanded(
              child: _buildSunnahTile(
                option: left,
                selected: sunnahIds.contains(left.id),
                isDark: isDark,
                isEn: isEn,
                cardBg: cardBg,
                textColor: textColor,
                accentColor: accentColor,
                goldColor: goldColor,
                onTap: () => setSheetState(() {
                  if (sunnahIds.contains(left.id)) {
                    sunnahIds.remove(left.id);
                  } else {
                    sunnahIds.add(left.id);
                  }
                }),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: right != null
                  ? _buildSunnahTile(
                      option: right,
                      selected: sunnahIds.contains(right.id),
                      isDark: isDark,
                      isEn: isEn,
                      cardBg: cardBg,
                      textColor: textColor,
                      accentColor: accentColor,
                      goldColor: goldColor,
                      onTap: () => setSheetState(() {
                        if (sunnahIds.contains(right.id)) {
                          sunnahIds.remove(right.id);
                        } else {
                          sunnahIds.add(right.id);
                        }
                      }),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      );
      if (i + 2 < items.length) {
        rows.add(const SizedBox(height: 8));
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? Colors.white12 : Colors.black12,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: textColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: accentColor.withAlpha(28),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  isEn ? '$selectedCount selected' : '$selectedCount dipilih',
                  style: TextStyle(
                    color: accentColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (note != null) ...[
            const SizedBox(height: 4),
            Text(
              note,
              style: TextStyle(color: subTextColor, fontSize: 11),
            ),
          ],
          const SizedBox(height: 10),
          ...rows,
        ],
      ),
    );
  }

  Widget _buildSunnahTile({
    required _SunnahOption option,
    required bool selected,
    required bool isDark,
    required bool isEn,
    required Color cardBg,
    required Color textColor,
    required Color accentColor,
    required Color goldColor,
    required VoidCallback onTap,
  }) {
    final label = isEn ? option.enLabel : option.idLabel;
    final activeBg =
        isDark ? accentColor.withAlpha(32) : accentColor.withAlpha(18);
    final borderColor = selected
        ? (option.id == 'sholat_taubat' ? goldColor : accentColor)
        : (isDark ? Colors.white24 : Colors.black12);

    return Material(
      color: selected ? activeBg : cardBg,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: onTap,
        child: Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: borderColor, width: selected ? 1.4 : 1),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 17,
                color: selected
                    ? (option.id == 'sholat_taubat' ? goldColor : accentColor)
                    : textColor.withAlpha(120),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 11.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showProfileBottomSheet(
    BuildContext context,
    bool isDark,
    bool isEn,
  ) async {
    final nameController = TextEditingController(text: _userName);
    String selectedGender = _userGender;

    final prefs = await SharedPreferences.getInstance();
    bool quranEnabled = prefs.getBool('quran_enabled') ?? false;
    Set<String> sunnahIds = _migrateLegacyRawatib(
      prefs.getStringList('enabled_sunnah_ids') ?? const [],
    );
    int taubatInterval =
        (prefs.getInt('taubat_interval_days') ?? 7).clamp(1, 30);

    final sheetBg = isDark ? const Color(0xFF102D21) : Colors.white;
    final fieldBg = isDark ? const Color(0xFF081C14) : const Color(0xFFF3F7F5);
    final textColor = isDark ? Colors.white : const Color(0xFF081C14);
    final subTextColor = isDark ? Colors.white70 : Colors.black54;
    final accentColor =
        isDark ? const Color(0xFF4FD1C5) : const Color(0xFF0F766E);
    final goldColor =
        isDark ? const Color(0xFFD4AF37) : const Color(0xFFB48A1E);

    if (!context.mounted) {
      nameController.dispose();
      return;
    }

    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: sheetBg,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setSheetState) => SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                18,
                18,
                18,
                MediaQuery.of(ctx).viewInsets.bottom + 18,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(ctx).size.height * 0.85,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          isEn ? 'User Profile' : 'Profil Pengguna',
                          style: TextStyle(
                            color: textColor,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        TextButton(
                          onPressed: () => setSheetState(() {
                            sunnahIds.clear();
                            quranEnabled = false;
                            taubatInterval = 7;
                          }),
                          child: Text(
                            'Reset',
                            style: TextStyle(color: goldColor),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextField(
                              controller: nameController,
                              style: TextStyle(color: textColor),
                              decoration: InputDecoration(
                                labelText:
                                    isEn ? 'Display Name' : 'Nama Panggilan',
                                labelStyle: TextStyle(color: subTextColor),
                                filled: true,
                                fillColor: fieldBg,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              isEn ? 'Gender' : 'Jenis Kelamin',
                              style: TextStyle(color: subTextColor, fontSize: 13),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: ChoiceChip(
                                    label: Center(
                                      child: Text(isEn ? 'Male' : 'Pria'),
                                    ),
                                    selected: selectedGender == 'pria',
                                    selectedColor: accentColor,
                                    labelStyle: TextStyle(
                                      color: selectedGender == 'pria'
                                          ? (isDark
                                              ? const Color(0xFF081C14)
                                              : Colors.white)
                                          : textColor,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    onSelected: (_) => setSheetState(
                                      () => selectedGender = 'pria',
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: ChoiceChip(
                                    label: Center(
                                      child: Text(isEn ? 'Female' : 'Wanita'),
                                    ),
                                    selected: selectedGender == 'wanita',
                                    selectedColor: accentColor,
                                    labelStyle: TextStyle(
                                      color: selectedGender == 'wanita'
                                          ? (isDark
                                              ? const Color(0xFF081C14)
                                              : Colors.white)
                                          : textColor,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    onSelected: (_) => setSheetState(
                                      () => selectedGender = 'wanita',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Container(
                              decoration: BoxDecoration(
                                color: fieldBg,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isDark
                                      ? Colors.white12
                                      : Colors.black12,
                                ),
                              ),
                              child: SwitchListTile(
                                value: quranEnabled,
                                activeThumbColor: accentColor,
                                title: Text(
                                  isEn
                                      ? 'Daily Tilawah Tab'
                                      : 'Tab Tilawah Harian',
                                  style: TextStyle(
                                    color: textColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  isEn
                                      ? 'Show daily Qur’an log tab'
                                      : 'Tampilkan tab catatan ngaji harian',
                                  style: TextStyle(
                                    color: subTextColor,
                                    fontSize: 12,
                                  ),
                                ),
                                onChanged: (v) =>
                                    setSheetState(() => quranEnabled = v),
                              ),
                            ),
                            const SizedBox(height: 14),
                            _buildSunnahCategorySection(
                              category: _SunnahCategory.prayer,
                              title: isEn ? 'Sunnah Prayers' : 'Sholat Sunnah',
                              note: null,
                              sunnahIds: sunnahIds,
                              isDark: isDark,
                              isEn: isEn,
                              cardBg: fieldBg,
                              textColor: textColor,
                              subTextColor: subTextColor,
                              accentColor: accentColor,
                              goldColor: goldColor,
                              setSheetState: setSheetState,
                            ),
                            if (sunnahIds.contains('sholat_taubat'))
                              Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: fieldBg,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: goldColor.withAlpha(110),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isEn
                                          ? 'Taubah Prayer Interval: every $taubatInterval day(s)'
                                          : 'Interval Sholat Taubat: tiap $taubatInterval hari',
                                      style: TextStyle(
                                        color: goldColor,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Slider(
                                      value: taubatInterval.toDouble(),
                                      min: 1,
                                      max: 30,
                                      divisions: 29,
                                      activeColor: goldColor,
                                      label: '$taubatInterval',
                                      onChanged: (v) => setSheetState(
                                        () => taubatInterval = v.round(),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            _buildSunnahCategorySection(
                              category: _SunnahCategory.rawatib,
                              title: isEn ? 'Rawatib Prayers' : 'Sholat Rawatib',
                              note: isEn
                                  ? 'Enable each Rawatib prayer & rakaat separately.'
                                  : 'Aktifkan masing-masing waktu & jumlah rakaat Rawatib.',
                              sunnahIds: sunnahIds,
                              isDark: isDark,
                              isEn: isEn,
                              cardBg: fieldBg,
                              textColor: textColor,
                              subTextColor: subTextColor,
                              accentColor: accentColor,
                              goldColor: goldColor,
                              setSheetState: setSheetState,
                            ),
                            _buildSunnahCategorySection(
                              category: _SunnahCategory.dhikr,
                              title: isEn
                                  ? 'Dhikr & Daily Practices'
                                  : 'Dzikir & Amalan',
                              note: null,
                              sunnahIds: sunnahIds,
                              isDark: isDark,
                              isEn: isEn,
                              cardBg: fieldBg,
                              textColor: textColor,
                              subTextColor: subTextColor,
                              accentColor: accentColor,
                              goldColor: goldColor,
                              setSheetState: setSheetState,
                            ),
                            _buildSunnahCategorySection(
                              category: _SunnahCategory.fasting,
                              title: isEn ? 'Sunnah Fasting' : 'Puasa Sunnah',
                              note: isEn
                                  ? 'Fasting cards appear only on their scheduled Hijri/weekly dates.'
                                  : 'Kartu puasa hanya muncul pada hari/bulan Hijriyah yang sesuai.',
                              sunnahIds: sunnahIds,
                              isDark: isDark,
                              isEn: isEn,
                              cardBg: fieldBg,
                              textColor: textColor,
                              subTextColor: subTextColor,
                              accentColor: accentColor,
                              goldColor: goldColor,
                              setSheetState: setSheetState,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        backgroundColor: accentColor,
                        foregroundColor:
                            isDark ? const Color(0xFF081C14) : Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () async {
                        final trimmed = nameController.text.trim();
                        final newName = trimmed.isEmpty ? 'User' : trimmed;
                        final latestPrefs =
                            await SharedPreferences.getInstance();
                        await latestPrefs.setString('user_name', newName);
                        await latestPrefs.setString(
                          'user_gender',
                          selectedGender,
                        );
                        await latestPrefs.setBool(
                          'quran_enabled',
                          quranEnabled,
                        );
                        await latestPrefs.setStringList(
                          'enabled_sunnah_ids',
                          sunnahIds.toList(),
                        );
                        await latestPrefs.setInt(
                          'taubat_interval_days',
                          taubatInterval,
                        );

                        if (!mounted) return;
                        setState(() {
                          _userName = newName;
                          _userGender = selectedGender;
                        });
                        widget.onProfileSaved?.call();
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
          ),
        ),
      );
    } finally {
      nameController.dispose();
    }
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
    BuildContext context,
    bool currentIsDark,
    bool isEn,
  ) {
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
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (user != null) ...[
                    Text(
                      isEn
                          ? 'Signed in as: ${user.email}'
                          : 'Masuk sebagai: ${user.email}',
                    ),
                    if (driveService.lastBackupTime != null)
                      Text(
                        '${isEn ? 'Last activity' : 'Aktivitas terakhir'}: ${driveService.lastBackupTime}',
                      ),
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
                    Text(
                      isEn
                          ? 'Not connected to Google Drive'
                          : 'Belum terhubung ke Google Drive',
                    ),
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
                      label: Text(
                        isEn ? 'Sign in with Google' : 'Masuk dengan Google',
                      ),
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
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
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
                            title: isEn ? 'Appearance Theme' : 'Tema Tampilan',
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
                            subtitle: 'Atma Kala • v0.1.beta2',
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