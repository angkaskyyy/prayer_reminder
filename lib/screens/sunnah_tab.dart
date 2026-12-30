import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:prayer_reminder/main.dart';

class _HijriDate {
  final int year;
  final int month; // 1 = Muharram ... 8 = Sya'ban, 9 = Ramadhan, 10 = Syawal, 12 = Dzulhijjah
  final int day;

  const _HijriDate(this.year, this.month, this.day);
}

class SunnahTab extends StatefulWidget {
  const SunnahTab({super.key});

  @override
  State<SunnahTab> createState() => _SunnahTabState();
}

class _SunnahTabState extends State<SunnahTab> {
  static const Map<
    String,
    (String idTitle, String enTitle, String idDesc, String enDesc)
  >
  _meta = {
    'dhuha': (
      'Sholat Dhuha',
      'Dhuha Prayer',
      'Sholat sunnah waktu dhuha (input rakaat)',
      'Forenoon sunnah prayer (rakaat input)',
    ),
    'tahajud': (
      'Sholat Tahajud',
      'Tahajud Prayer',
      'Sholat sunnah sepertiga malam (input rakaat)',
      'Late-night sunnah prayer (rakaat input)',
    ),
    'witir': (
      'Sholat Witir',
      'Witr Prayer',
      'Sholat sunnah penutup malam',
      'Closing night sunnah prayer',
    ),
    'sholat_taubat': (
      'Sholat Taubat',
      'Taubah Prayer',
      'Sholat sunnah memohon ampunan sesuai interval',
      'Repentance sunnah prayer by interval',
    ),
    'rawatib_subuh_qabliyah': (
      'Qabliyah Subuh',
      'Fajr Qabliyah',
      'Sholat sunnah 2 rakaat sebelum Subuh',
      '2-rakaat sunnah prayer before Fajr',
    ),
    'rawatib_dzuhur_qabliyah': (
      'Qabliyah Dzuhur',
      'Dhuhr Qabliyah',
      'Sholat sunnah 4 rakaat sebelum Dzuhur',
      '4-rakaat sunnah prayer before Dhuhr',
    ),
    'rawatib_dzuhur_badiyah': (
      "Ba'diyah Dzuhur",
      "Dhuhr Ba'diyah",
      'Sholat sunnah 4 rakaat setelah Dzuhur',
      '4-rakaat sunnah prayer after Dhuhr',
    ),
    'rawatib_ashar_qabliyah': (
      'Qabliyah Ashar',
      'Asr Qabliyah',
      'Sholat sunnah 4 rakaat sebelum Ashar',
      '4-rakaat sunnah prayer before Asr',
    ),
    'rawatib_maghrib_qabliyah': (
      'Qabliyah Maghrib',
      'Maghrib Qabliyah',
      'Sholat sunnah 2 rakaat sebelum Maghrib',
      '2-rakaat sunnah prayer before Maghrib',
    ),
    'rawatib_maghrib_badiyah': (
      "Ba'diyah Maghrib",
      "Maghrib Ba'diyah",
      'Sholat sunnah 2 rakaat setelah Maghrib',
      '2-rakaat sunnah prayer after Maghrib',
    ),
    'rawatib_isya_qabliyah': (
      'Qabliyah Isya',
      'Isha Qabliyah',
      'Sholat sunnah 2 rakaat sebelum Isya',
      '2-rakaat sunnah prayer before Isha',
    ),
    'rawatib_isya_badiyah': (
      "Ba'diyah Isya",
      "Isha Ba'diyah",
      'Sholat sunnah 2 rakaat setelah Isya',
      '2-rakaat sunnah prayer after Isha',
    ),
    'dzikir_pagi': (
      'Dzikir Pagi',
      'Morning Dhikr',
      'Bacaan dzikir setelah Subuh',
      'Dhikr after Fajr',
    ),
    'dzikir_petang': (
      'Dzikir Petang',
      'Evening Dhikr',
      'Bacaan dzikir setelah Ashar',
      'Dhikr after Asr',
    ),
    'shalawat': (
      'Shalawat',
      'Salawat',
      'Amalan shalawat harian',
      'Daily salawat practice',
    ),
    'sedekah_harian': (
      'Sedekah Harian',
      'Daily Charity',
      'Sedekah rutin harian',
      'Daily voluntary charity',
    ),
    'puasa_senin_kamis': (
      'Puasa Senin–Kamis',
      'Monday–Thursday Fasting',
      'Puasa sunnah rutin Senin & Kamis',
      'Weekly Monday & Thursday fasting',
    ),
    'puasa_ayyamul_bidh': (
      'Puasa Ayyamul Bidh',
      'Ayyamul Bidh Fasting',
      'Puasa sunnah tanggal 13, 14, 15 Hijriyah',
      '13th, 14th, 15th Hijri-month fasting',
    ),
    'puasa_daud': (
      'Puasa Daud',
      'David Fasting',
      'Puasa sunnah selang sehari',
      'Alternate-day fasting',
    ),
    'puasa_asyura': (
      'Puasa Asyura',
      'Ashura Fasting',
      'Puasa sunnah 10 Muharram',
      '10th Muharram fasting',
    ),
    'puasa_arafah': (
      'Puasa Arafah',
      'Arafah Fasting',
      'Puasa sunnah 9 Dzulhijjah',
      '9th Dhu al-Hijjah fasting',
    ),
    'puasa_syawal': (
      'Puasa Syawal',
      'Shawwal Fasting',
      'Puasa sunnah 6 hari pilihan di bulan Syawal',
      'Six chosen fasting days in Shawwal',
    ),
    'puasa_syaban': (
      "Puasa Nisfu Sya'ban",
      "Nisfu Sha'ban Fasting",
      "Puasa sunnah 1 hari pada 15 Sya'ban",
      "Single-day fasting on 15th Sha'ban",
    ),
  };

  DateTime _selectedDate = DateTime.now();
  DateTime _firstInstallDate = DateTime.now();
  List<String> _enabledIds = [];
  int _dzulhijjahOffset = 0; // -3 s.d. +3 hari
  int _taubatIntervalDays = 7;
  Set<String> _syawalDates = {}; // Format yyyy-MM-dd (maks 6 tanggal per tahun Hijriyah)
  Map<String, dynamic> _dayLogs = {};
  Map<String, String> _lastDoneDate = {};
  bool _loading = true;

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

  String get _dateKey => DateFormat('yyyy-MM-dd').format(_selectedDate);

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  _HijriDate _toHijri(DateTime date, {int dayOffset = 0}) {
    final adjusted = DateTime(date.year, date.month, date.day)
        .add(Duration(days: dayOffset));
    final y = adjusted.year;
    final m = adjusted.month;
    final d = adjusted.day;

    final a = ((14 - m) / 12).floor();
    final y2 = y + 4800 - a;
    final m2 = m + 12 * a - 3;
    final jd = d +
        ((153 * m2 + 2) / 5).floor() +
        365 * y2 +
        (y2 / 4).floor() -
        (y2 / 100).floor() +
        (y2 / 400).floor() -
        32045;

    final l = jd - 1948440 + 10632;
    final n = ((l - 1) / 10631).floor();
    final l2 = l - 10631 * n + 354;
    final j = (((10985 - l2) / 5316).floor()) *
            (((50 * l2) / 17719).floor()) +
        ((l2 / 5670).floor()) * (((43 * l2) / 15238).floor());
    final l3 = l2 -
        (((30 - j) / 15).floor()) * (((17719 * j) / 50).floor()) -
        ((j / 16).floor()) * (((15238 * j) / 43).floor()) +
        29;
    final hMonth = ((24 * l3) / 709).floor();
    final hDay = l3 - ((709 * hMonth) / 24).floor();
    final hYear = 30 * n + j - 30;

    return _HijriDate(hYear, hMonth, hDay);
  }

  bool _isForbiddenFastingDay(_HijriDate h) {
    if (h.month == 10 && h.day == 1) return true; // 1 Syawal (Idul Fitri)
    if (h.month == 12 && (h.day >= 10 && h.day <= 13)) {
      return true; // 10-13 Dzulhijjah
    }
    return false;
  }

  List<String> _migrateLegacyIds(List<String> rawIds) {
    final out = <String>[];
    for (final id in rawIds) {
      if (id == 'rawatib_qabliyah') {
        out.addAll(const [
          'rawatib_subuh_qabliyah',
          'rawatib_dzuhur_qabliyah',
          'rawatib_ashar_qabliyah',
          'rawatib_maghrib_qabliyah',
          'rawatib_isya_qabliyah',
        ]);
      } else if (id == 'rawatib_badiyah') {
        out.addAll(const [
          'rawatib_dzuhur_badiyah',
          'rawatib_maghrib_badiyah',
          'rawatib_isya_badiyah',
        ]);
      } else {
        out.add(id);
      }
    }
    return out.toSet().where((id) => _meta.containsKey(id)).toList();
  }

  bool _isItemVisibleForSelectedDate(String id) {
    final hijriDefault = _toHijri(_selectedDate);
    final hijriShifted = _toHijri(_selectedDate, dayOffset: _dzulhijjahOffset);

    switch (id) {
      case 'puasa_senin_kamis':
        if (hijriDefault.month == 9 || _isForbiddenFastingDay(hijriDefault)) {
          return false;
        }
        return _selectedDate.weekday == DateTime.monday ||
            _selectedDate.weekday == DateTime.thursday;

      case 'puasa_ayyamul_bidh':
        final h = hijriDefault.month == 12 ? hijriShifted : hijriDefault;
        if (h.month == 9 || _isForbiddenFastingDay(h)) return false;
        return h.day == 13 || h.day == 14 || h.day == 15;

      case 'puasa_asyura':
        return hijriDefault.month == 1 && hijriDefault.day == 10;

      case 'puasa_arafah':
        return hijriShifted.month == 12 && hijriShifted.day == 9;

      case 'puasa_syaban':
        // Sesuai fiqih: 1 hari pada Nisfu Sya'ban (15 Sya'ban)
        return hijriDefault.month == 8 && hijriDefault.day == 15;

      case 'puasa_syawal':
        // Hanya muncul di bulan Syawal (mulai 2 Syawal) pada tanggal yang dipilih user
        if (hijriDefault.month != 10 || hijriDefault.day < 2) return false;
        return _syawalDates.contains(_dateKey);

      case 'puasa_daud':
        if (hijriDefault.month == 9 || _isForbiddenFastingDay(hijriDefault)) {
          return false;
        }
        final selOnly = DateTime(
          _selectedDate.year,
          _selectedDate.month,
          _selectedDate.day,
        );
        final diffDays = selOnly.difference(_firstInstallDate).inDays;
        return diffDays.abs() % 2 == 0;

      default:
        return true;
    }
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final installStr = prefs.getString('first_install_date');
    final installDate =
        installStr != null ? DateTime.parse(installStr) : today;

    final rawIds = prefs.getStringList('enabled_sunnah_ids') ?? const [];
    final offset =
        (prefs.getInt('dzulhijjah_correction_days') ?? 0).clamp(-3, 3);
    final taubatInterval =
        (prefs.getInt('taubat_interval_days') ?? 7).clamp(1, 365);
    final syawalList = prefs.getStringList('syawal_selected_dates') ?? const [];

    Map<String, dynamic> logs = {};
    final rawLog = prefs.getString('sunnah_log_$_dateKey');
    if (rawLog != null) {
      final decoded = jsonDecode(rawLog);
      if (decoded is Map<String, dynamic>) logs = decoded;
    }

    Map<String, String> lastDates = {};
    final rawLast = prefs.getString('sunnah_last_date');
    if (rawLast != null) {
      final decoded = jsonDecode(rawLast);
      if (decoded is Map) {
        lastDates =
            decoded.map((k, v) => MapEntry(k.toString(), v.toString()));
      }
    }

    if (!mounted) return;
    setState(() {
      _firstInstallDate = installDate;
      _enabledIds = _migrateLegacyIds(rawIds);
      _dzulhijjahOffset = offset;
      _taubatIntervalDays = taubatInterval;
      _syawalDates = syawalList.toSet();
      _dayLogs = logs;
      _lastDoneDate = lastDates;
      _loading = false;
    });
  }

  Future<void> _openSyawalDatePickerSheet(int hijriYear) async {
    // Kumpulkan semua tanggal Masehi yang jatuh pada 2..30 Syawal tahun Hijriyah aktif
    final syawalCandidates = <(DateTime date, int hDay)>[];
    final scanStart = _selectedDate.subtract(const Duration(days: 32));
    for (int i = 0; i <= 64; i++) {
      final candidate = DateTime(
        scanStart.year,
        scanStart.month,
        scanStart.day + i,
      );
      final h = _toHijri(candidate);
      if (h.year == hijriYear && h.month == 10 && h.day >= 2) {
        syawalCandidates.add((candidate, h.day));
      }
    }

    final candidateKeys = syawalCandidates
        .map((e) => DateFormat('yyyy-MM-dd').format(e.$1))
        .toSet();

    // Pertahankan pilihan tahun lain, kelola pilihan untuk tahun Syawal ini
    final otherYearDates =
        _syawalDates.where((k) => !candidateKeys.contains(k)).toSet();
    final selectedForThisYear =
        _syawalDates.where((k) => candidateKeys.contains(k)).toSet();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.78,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _isEn
                            ? 'Choose 6 Shawwal Dates'
                            : 'Pilih 6 Tanggal Puasa Syawal',
                        style: TextStyle(
                          color: _textColor,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _tealAccent.withAlpha(30),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${selectedForThisYear.length} / 6',
                          style: TextStyle(
                            color: _tealAccent,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _isEn
                        ? 'Select up to 6 days in Shawwal ${hijriYear}H. The fasting card will appear only on those dates.'
                        : 'Pilih maksimal 6 hari di bulan Syawal ${hijriYear}H. Kartu puasa hanya muncul pada tanggal terpilih.',
                    style: TextStyle(color: _mutedTextColor, fontSize: 12),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: GridView.builder(
                      itemCount: syawalCandidates.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        childAspectRatio: 2.05,
                      ),
                      itemBuilder: (_, idx) {
                        final item = syawalCandidates[idx];
                        final key = DateFormat('yyyy-MM-dd').format(item.$1);
                        final isSel = selectedForThisYear.contains(key);
                        final canSelect = isSel || selectedForThisYear.length < 6;

                        return InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: !canSelect
                              ? null
                              : () => setSheetState(() {
                                    if (isSel) {
                                      selectedForThisYear.remove(key);
                                    } else {
                                      selectedForThisYear.add(key);
                                    }
                                  }),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            decoration: BoxDecoration(
                              color: isSel
                                  ? _tealAccent.withAlpha(35)
                                  : _innerSurfaceColor,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSel
                                    ? _tealAccent
                                    : (canSelect
                                        ? _dividerColor
                                        : _dividerColor.withAlpha(40)),
                                width: isSel ? 1.4 : 1,
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '${item.$2} Syawal',
                                  style: TextStyle(
                                    color: canSelect
                                        ? _textColor
                                        : _mutedTextColor,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  DateFormat('d MMM').format(item.$1),
                                  style: TextStyle(
                                    color: isSel ? _tealAccent : _subTextColor,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: _goldAccent),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () =>
                              setSheetState(() => selectedForThisYear.clear()),
                          child: Text(
                            'Reset',
                            style: TextStyle(color: _goldAccent),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _tealAccent,
                            foregroundColor: _isDark
                                ? const Color(0xFF081C14)
                                : Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () async {
                            final prefs = await SharedPreferences.getInstance();
                            final combined = {
                              ...otherYearDates,
                              ...selectedForThisYear,
                            }.toList()
                              ..sort();
                            await prefs.setStringList(
                              'syawal_selected_dates',
                              combined,
                            );
                            if (ctx.mounted) Navigator.pop(ctx);
                            await _loadData();
                          },
                          child: Text(
                            _isEn ? 'Save Dates' : 'Simpan Tanggal',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<int?> _askRakaat(String id, String title) async {
    final ctrl = TextEditingController(text: '2');
    String? errorText;
    try {
      final res = await showDialog<int>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setDialogState) => AlertDialog(
            backgroundColor: _cardColor,
            title: Text(
              _isEn ? 'Rakaat for $title' : 'Jumlah Rakaat $title',
              style: TextStyle(color: _textColor, fontSize: 17),
            ),
            content: TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              style: TextStyle(color: _textColor),
              decoration: InputDecoration(
                hintText: '2, 4, 6, 8...',
                errorText: errorText,
                filled: true,
                fillColor: _innerSurfaceColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, null),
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
                onPressed: () {
                  final parsed = int.tryParse(ctrl.text.trim());
                  if (parsed == null || parsed <= 0 || parsed % 2 != 0) {
                    setDialogState(() {
                      errorText = _isEn
                          ? 'Enter an even number > 0'
                          : 'Masukkan bilangan genap > 0';
                    });
                    return;
                  }
                  Navigator.pop(ctx, parsed);
                },
                child: Text(_isEn ? 'Save' : 'Simpan'),
              ),
            ],
          ),
        ),
      );
      return res;
    } finally {
      ctrl.dispose();
    }
  }

  Future<void> _setStatus(String id, String status, {int? rakaat}) async {
    final prefs = await SharedPreferences.getInstance();
    final updated = Map<String, dynamic>.from(_dayLogs);
    final entry = <String, dynamic>{'status': status};
    if (rakaat != null) {
      entry['rakaat'] = rakaat;
    }
    updated[id] = entry;
    await prefs.setString('sunnah_log_$_dateKey', jsonEncode(updated));

    if (status == 'DILAKSANAKAN') {
      final updatedLast = Map<String, String>.from(_lastDoneDate);
      updatedLast[id] = _dateKey;
      await prefs.setString('sunnah_last_date', jsonEncode(updatedLast));
    }

    await _loadData();
  }

  Future<void> _showDzulhijjahOffsetSheet() async {
    int tempOffset = _dzulhijjahOffset;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: _cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _isEn
                      ? '1 Dhu al-Hijjah Adjustment'
                      : 'Koreksi 1 Dzulhijjah',
                  style: TextStyle(
                    color: _textColor,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _isEn
                      ? 'Shift -3 to +3 days for Dhu al-Hijjah fasting dates.'
                      : 'Geser -3 hingga +3 hari untuk penyesuaian puasa Dzulhijjah.',
                  style: TextStyle(color: _mutedTextColor, fontSize: 12),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: tempOffset > -3
                          ? () => setSheetState(() => tempOffset--)
                          : null,
                      icon: Icon(
                        Icons.remove_circle_outline,
                        color: _tealAccent,
                      ),
                    ),
                    Text(
                      tempOffset > 0 ? '+$tempOffset Hari' : '$tempOffset Hari',
                      style: TextStyle(
                        color: _textColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    IconButton(
                      onPressed: tempOffset < 3
                          ? () => setSheetState(() => tempOffset++)
                          : null,
                      icon: Icon(Icons.add_circle_outline, color: _tealAccent),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _tealAccent,
                    foregroundColor:
                        _isDark ? const Color(0xFF081C14) : Colors.white,
                  ),
                  onPressed: () async {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setInt('dzulhijjah_correction_days', tempOffset);
                    if (ctx.mounted) Navigator.pop(ctx);
                    await _loadData();
                  },
                  child: Text(_isEn ? 'Apply' : 'Terapkan'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final offsetLabel = _dzulhijjahOffset >= 0
        ? '+$_dzulhijjahOffset'
        : '$_dzulhijjahOffset';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(Icons.star_rounded, color: _goldAccent, size: 26),
              const SizedBox(width: 10),
              Text(
                _isEn ? 'Sunnah Worship' : 'Ibadah Sunnah',
                style: TextStyle(
                  color: _textColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 19,
                ),
              ),
            ],
          ),
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: _showDzulhijjahOffsetSheet,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: _cardColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _goldAccent),
              ),
              child: Row(
                children: [
                  Icon(Icons.tune_rounded, color: _tealAccent, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    'Dzulhijjah ($offsetLabel)',
                    style: TextStyle(
                      color: _tealAccent,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyCalendar() {
    final startOfWeek = _selectedDate.subtract(
      Duration(days: _selectedDate.weekday % 7),
    );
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

    final selectedTextColor = _isDark ? const Color(0xFF081C14) : Colors.white;
    final disabledTextColor = _isDark ? Colors.white24 : Colors.black26;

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
                    _selectedDate = _selectedDate.subtract(
                      const Duration(days: 7),
                    );
                  });
                  _loadData();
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

                    return Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: isBeforeInstall
                            ? null
                            : () {
                                setState(() => _selectedDate = date);
                                _loadData();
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
                  _loadData();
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

  Widget _buildSyawalPlannerBanner(_HijriDate hijri) {
    final countInSyawal = _syawalDates.where((k) {
      final parsed = DateTime.tryParse(k);
      if (parsed == null) return false;
      final h = _toHijri(parsed);
      return h.year == hijri.year && h.month == 10;
    }).length;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _tealAccent.withAlpha(140)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: _innerSurfaceColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.event_available_rounded, color: _tealAccent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isEn
                      ? 'Shawwal Fasting Schedule ($countInSyawal/6)'
                      : 'Jadwal Puasa Syawal ($countInSyawal/6)',
                  style: TextStyle(
                    color: _textColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  countInSyawal == 0
                      ? (_isEn
                          ? 'Pick your 6 fasting dates in Shawwal first.'
                          : 'Tentukan dulu 6 tanggal puasa Syawalmu.')
                      : (_isEn
                          ? 'Tap to adjust your selected Shawwal dates.'
                          : 'Ketuk untuk ubah tanggal Syawal pilihanmu.'),
                  style: TextStyle(color: _subTextColor, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: _tealAccent),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            ),
            onPressed: () => _openSyawalDatePickerSheet(hijri.year),
            child: Text(
              countInSyawal == 0
                  ? (_isEn ? 'Set Dates' : 'Atur')
                  : (_isEn ? 'Edit' : 'Ubah'),
              style: TextStyle(
                color: _tealAccent,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSunnahCard(String id) {
    final info = _meta[id]!;
    final title = _isEn ? info.$2 : info.$1;
    final desc = _isEn ? info.$4 : info.$3;
    final requiresRakaat = id == 'dhuha' || id == 'tahajud';

    final entry = _dayLogs[id] as Map<String, dynamic>?;
    final status = (entry?['status'] as String?) ?? 'PENDING';
    final rakaat = entry?['rakaat'] as int?;
    final isDone = status == 'DILAKSANAKAN';
    final isSkipped = status == 'TIDAK';

    final badgeLabel = isDone
        ? (_isEn ? 'COMPLETED' : 'DILAKSANAKAN')
        : isSkipped
            ? (_isEn ? 'NOT DONE' : 'TIDAK')
            : 'PENDING';
    final badgeBg = isSkipped ? _goldAccent : _tealAccent;
    final badgeText = isSkipped
        ? const Color(0xFF081C14)
        : (_isDark ? const Color(0xFF081C14) : Colors.white);

    String statusLine = desc;
    if (isDone && rakaat != null) {
      statusLine = _isEn
          ? 'Completed ($rakaat rakaat)'
          : 'Dilaksanakan ($rakaat rakaat)';
    } else if (id == 'sholat_taubat') {
      final last = _lastDoneDate[id];
      statusLine = last != null
          ? (_isEn
              ? 'Interval: every $_taubatIntervalDays day(s) • Last: $last'
              : 'Interval: tiap $_taubatIntervalDays hari • Terakhir: $last')
          : (_isEn
              ? 'Interval: every $_taubatIntervalDays day(s)'
              : 'Interval: tiap $_taubatIntervalDays hari');
    } else if (id == 'puasa_arafah') {
      final hijri = _toHijri(_selectedDate, dayOffset: _dzulhijjahOffset);
      statusLine = _isEn
          ? '9 Dhu al-Hijjah ${hijri.year}H (offset $_dzulhijjahOffset d)'
          : '9 Dzulhijjah ${hijri.year}H (koreksi $_dzulhijjahOffset hari)';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _goldAccent.withAlpha(_isDark ? 90 : 120)),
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
                child: Icon(Icons.mosque_outlined, color: _tealAccent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: _textColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      desc,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: _subTextColor, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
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
            statusLine,
            style: TextStyle(
              color: isSkipped ? _goldAccent : _tealAccent,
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
                      side: BorderSide(color: _tealAccent),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () async {
                      if (requiresRakaat) {
                        final count = await _askRakaat(id, title);
                        if (count == null) return;
                        await _setStatus(id, 'DILAKSANAKAN', rakaat: count);
                      } else {
                        await _setStatus(id, 'DILAKSANAKAN');
                      }
                    },
                    child: Text(
                      _isEn ? '✓ Performed' : '✓ Melaksanakan',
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
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: _goldAccent),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => _setStatus(id, 'TIDAK'),
                    child: Text(
                      _isEn ? '✕ No' : '✕ Tidak',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _goldAccent,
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
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: appThemeNotifier,
      builder: (context, themeMode, _) {
        return ValueListenableBuilder<String>(
          valueListenable: appLangNotifier,
          builder: (context, lang, _) {
            final hijriToday = _toHijri(_selectedDate);
            final showSyawalPlanner =
                _enabledIds.contains('puasa_syawal') &&
                hijriToday.month == 10 &&
                hijriToday.day >= 2;
            final visibleIds =
                _enabledIds.where(_isItemVisibleForSelectedDate).toList();

            return Scaffold(
              backgroundColor: _bgColor,
              body: SafeArea(
                child: Column(
                  children: [
                    _buildHeader(),
                    Expanded(
                      child: _loading
                          ? const Center(child: CircularProgressIndicator())
                          : ListView(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                4,
                                16,
                                100,
                              ),
                              children: [
                                _buildWeeklyCalendar(),
                                const SizedBox(height: 14),
                                if (showSyawalPlanner)
                                  _buildSyawalPlannerBanner(hijriToday),
                                if (_enabledIds.isEmpty)
                                  Container(
                                    padding: const EdgeInsets.all(20),
                                    decoration: BoxDecoration(
                                      color: _cardColor,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(color: _dividerColor),
                                    ),
                                    child: Text(
                                      _isEn
                                          ? 'No sunnah items selected. Enable them in Settings > Profile.'
                                          : 'Belum ada ibadah sunnah yang dipilih. Aktifkan di Pengaturan > Profil.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(color: _mutedTextColor),
                                    ),
                                  )
                                else if (visibleIds.isEmpty)
                                  Container(
                                    padding: const EdgeInsets.all(20),
                                    decoration: BoxDecoration(
                                      color: _cardColor,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(color: _dividerColor),
                                    ),
                                    child: Text(
                                      _isEn
                                          ? 'No scheduled sunnah practices on this date.'
                                          : 'Tidak ada jadwal ibadah sunnah pada tanggal ini.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(color: _mutedTextColor),
                                    ),
                                  )
                                else
                                  ...visibleIds.map(_buildSunnahCard),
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
}