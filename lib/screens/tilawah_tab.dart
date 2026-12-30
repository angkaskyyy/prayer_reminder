import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:prayer_reminder/main.dart';

class TilawahTab extends StatefulWidget {
  const TilawahTab({super.key});

  @override
  State<TilawahTab> createState() => _TilawahTabState();
}

class _TilawahTabState extends State<TilawahTab> {
  DateTime _selectedDate = DateTime.now();
  DateTime _firstInstallDate = DateTime.now();
  bool _quranEnabled = false;
  bool _loading = true;

  String _status = 'PENDING';
  int? _page;
  int? _juz;
  String _surahAyah = '';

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

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final installStr = prefs.getString('first_install_date');
    final installDate =
        installStr != null ? DateTime.parse(installStr) : today;

    final enabled = prefs.getBool('quran_enabled') ?? false;
    final raw = prefs.getString('tilawah_log_$_dateKey');

    String status = 'PENDING';
    int? page;
    int? juz;
    String surahAyah = '';

    if (raw != null && raw.isNotEmpty) {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        status = (decoded['status'] as String?) ?? 'PENDING';
        page = decoded['page'] as int?;
        juz = decoded['juz'] as int?;
        surahAyah = (decoded['surah_ayah'] as String?) ?? '';
      }
    }

    if (!mounted) return;
    setState(() {
      _firstInstallDate = installDate;
      _quranEnabled = enabled;
      _status = status;
      _page = page;
      _juz = juz;
      _surahAyah = surahAyah;
      _loading = false;
    });
  }

  Future<void> _saveLog({
    required String status,
    int? page,
    int? juz,
    String surahAyah = '',
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final payload = {
      'status': status,
      'page': page,
      'juz': juz,
      'surah_ayah': surahAyah,
    };
    await prefs.setString('tilawah_log_$_dateKey', jsonEncode(payload));
    await _loadData();
  }

  Future<void> _openTilawahPopup() async {
    final pageController = TextEditingController(
      text: _page != null && _page! > 0 ? '$_page' : '',
    );
    final juzController = TextEditingController(
      text: _juz != null && _juz! > 0 ? '$_juz' : '',
    );
    final surahController = TextEditingController(text: _surahAyah);
    String? errorText;

    try {
      final rawResult = await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setDialogState) => AlertDialog(
            backgroundColor: _cardColor,
            title: Text(
              _isEn ? 'Tilawah Log' : 'Catatan Tilawah',
              style: TextStyle(color: _textColor, fontSize: 17),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: pageController,
                    keyboardType: TextInputType.number,
                    style: TextStyle(color: _textColor),
                    decoration: InputDecoration(
                      labelText: _isEn ? 'Page' : 'Halaman',
                      hintText: '1 - 604',
                      filled: true,
                      fillColor: _innerSurfaceColor,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: juzController,
                    keyboardType: TextInputType.number,
                    style: TextStyle(color: _textColor),
                    decoration: InputDecoration(
                      labelText: 'Juz',
                      hintText: '1 - 30',
                      filled: true,
                      fillColor: _innerSurfaceColor,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: surahController,
                    textCapitalization: TextCapitalization.sentences,
                    style: TextStyle(color: _textColor),
                    decoration: InputDecoration(
                      labelText: _isEn ? 'Surah & Ayah' : 'Surat & Ayat',
                      hintText: _isEn
                          ? 'e.g., Al-Baqarah 1-20'
                          : 'Contoh: Al-Baqarah 1-20',
                      filled: true,
                      fillColor: _innerSurfaceColor,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  if (errorText != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      errorText!,
                      style: TextStyle(color: _goldAccent, fontSize: 12),
                    ),
                  ],
                ],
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
                  final page = int.tryParse(pageController.text.trim());
                  final juz = int.tryParse(juzController.text.trim());
                  final surah = surahController.text.trim();

                  if (page == null ||
                      page < 1 ||
                      page > 604 ||
                      juz == null ||
                      juz < 1 ||
                      juz > 30 ||
                      surah.isEmpty) {
                    setDialogState(() {
                      errorText = _isEn
                          ? 'Fill page (1-604), juz (1-30), and surah/ayah.'
                          : 'Isi halaman (1-604), juz (1-30), serta surat & ayat.';
                    });
                    return;
                  }

                  Navigator.pop(ctx, {
                    'page': page,
                    'juz': juz,
                    'surah_ayah': surah,
                  });
                },
                child: Text(_isEn ? 'Save' : 'Simpan'),
              ),
            ],
          ),
        ),
      );

      if (rawResult is! Map) return;
      await _saveLog(
        status: 'DILAKSANAKAN',
        page: rawResult['page'] as int,
        juz: rawResult['juz'] as int,
        surahAyah: rawResult['surah_ayah'] as String,
      );
    } finally {
      pageController.dispose();
      juzController.dispose();
      surahController.dispose();
    }
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(Icons.menu_book_rounded, color: _goldAccent, size: 26),
              const SizedBox(width: 10),
              Text(
                _isEn ? 'Daily Tilawah' : 'Tilawah Harian',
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
            onTap: _loadData,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: _cardColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _goldAccent),
              ),
              child: Row(
                children: [
                  Icon(Icons.refresh_rounded, color: _tealAccent, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    _isEn ? 'Refresh' : 'Muat Ulang',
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
                    _selectedDate =
                        _selectedDate.subtract(const Duration(days: 7));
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

  Widget _buildTilawahCard() {
    final isDone = _status == 'DILAKSANAKAN';
    final isSkipped = _status == 'TIDAK';

    final badgeLabel = isDone
        ? (_isEn ? 'COMPLETED' : 'DILAKSANAKAN')
        : isSkipped
            ? (_isEn ? 'SKIPPED' : 'TIDAK')
            : 'PENDING';
    final badgeBg = isSkipped ? _goldAccent : _tealAccent;
    final badgeText = isSkipped
        ? const Color(0xFF081C14)
        : (_isDark ? const Color(0xFF081C14) : Colors.white);

    final detailText = isDone
        ? (_isEn
            ? 'Page $_page • Juz $_juz • $_surahAyah'
            : 'Hal. $_page • Juz $_juz • $_surahAyah')
        : isSkipped
            ? (_isEn
                ? 'Marked as not completed today'
                : 'Ditandai tidak tilawah hari ini')
            : (_isEn
                ? 'Daily Qur’an recitation target'
                : 'Target bacaan Al-Qur’an harian');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _goldAccent.withAlpha(_isDark ? 110 : 140)),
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
                child: Icon(Icons.menu_book_rounded, color: _goldAccent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isEn ? 'Daily Tilawah' : 'Tilawah Harian',
                      style: TextStyle(
                        color: _textColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _isEn
                          ? 'Page, Juz, and Surah/Ayah'
                          : 'Halaman, Juz, dan Surat & Ayat',
                      style: TextStyle(color: _subTextColor, fontSize: 12),
                    ),
                  ],
                ),
              ),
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
            detailText,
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
                    onPressed: _openTilawahPopup,
                    child: Text(
                      isDone
                          ? (_isEn ? '✎ Edit Log' : '✎ Ubah Ya')
                          : (_isEn ? '✓ Yes' : '✓ Ya'),
                      style: TextStyle(
                        color: _tealAccent,
                        fontSize: 13,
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
                    onPressed: () => _saveLog(status: 'TIDAK'),
                    child: Text(
                      _isEn ? '✕ No' : '✕ Tidak',
                      style: TextStyle(
                        color: _goldAccent,
                        fontSize: 13,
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
                              padding:
                                  const EdgeInsets.fromLTRB(16, 4, 16, 100),
                              children: [
                                _buildWeeklyCalendar(),
                                const SizedBox(height: 14),
                                if (!_quranEnabled)
                                  Container(
                                    padding: const EdgeInsets.all(20),
                                    decoration: BoxDecoration(
                                      color: _cardColor,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(color: _dividerColor),
                                    ),
                                    child: Text(
                                      _isEn
                                          ? 'Tilawah module is disabled in Settings > Profile.'
                                          : 'Modul Tilawah dinonaktifkan di Pengaturan > Profil.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(color: _mutedTextColor),
                                    ),
                                  )
                                else
                                  _buildTilawahCard(),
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