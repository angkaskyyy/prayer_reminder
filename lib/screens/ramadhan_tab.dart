import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:prayer_reminder/main.dart';
import 'package:prayer_reminder/services/khgt_calendar_service.dart';

class RamadhanTab extends StatefulWidget {
  const RamadhanTab({super.key});

  @override
  State<RamadhanTab> createState() => _RamadhanTabState();
}

class _RamadhanTabState extends State<RamadhanTab> {
  DateTime _selectedDate = DateTime.now();
  DateTime _firstInstallDate = DateTime.now();
  String _userGender = 'pria';

  Map<int, KhgtYearRange> _calendarMap = {};
  bool _isOnlineKhgt = false;

  bool _forceRamadhanTestMode = true;
  int _khgtOffsetStart = 0; // Koreksi 1 Ramadhan (-3 s.d. +3 hari)
  int _khgtOffsetSyawal = 0; // Koreksi 1 Syawal (-3 s.d. +3 hari)

  String _puasaStatus = 'PENDING';
  String _puasaTime = '';
  String _puasaReason = '';
  bool _puasaPerluQodho = false;

  String _tarawihStatus = 'PENDING';
  String _tarawihRakaat = '';
  String _tarawihReason = '';

  bool get _isDark => appThemeNotifier.value == ThemeMode.dark;
  bool get _isEn => appLangNotifier.value == 'en';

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
  }

  String get _dateKey => DateFormat('yyyy-MM-dd').format(_selectedDate);

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final installStr = prefs.getString('first_install_date');
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final installDate =
        installStr != null ? DateTime.parse(installStr) : today;

    // 1. Muat cache lokal / fallback bawaan dulu agar UI tampil instan
    final initialMap = await KhgtCalendarService.instance.loadCalendarMap();
    final initialOnline = await KhgtCalendarService.instance.isUsingOnlineData();

    if (!mounted) return;
    setState(() {
      _firstInstallDate = installDate;
      _userGender = prefs.getString('user_gender') ?? 'pria';
      _forceRamadhanTestMode =
          prefs.getBool('ramadhan_force_test_mode') ?? true;
      _khgtOffsetStart = prefs.getInt('ramadhan_khgt_offset_start') ?? 0;
      _khgtOffsetSyawal = prefs.getInt('ramadhan_khgt_offset_syawal') ?? 0;
      _calendarMap = initialMap;
      _isOnlineKhgt = initialOnline;
    });

    await _loadDailyStatuses();

    // 2. Sinkronisasi online di latar belakang (Hybrid Online-first)
    final synced = await KhgtCalendarService.instance.syncFromOnline();
    if (synced && mounted) {
      final updatedMap = await KhgtCalendarService.instance.loadCalendarMap();
      if (!mounted) return;
      setState(() {
        _calendarMap = updatedMap;
        _isOnlineKhgt = true;
      });
    }
  }

  Future<void> _loadDailyStatuses() async {
    final prefs = await SharedPreferences.getInstance();
    final key = _dateKey;

    if (!mounted) return;
    setState(() {
      _userGender = prefs.getString('user_gender') ?? _userGender;
      _puasaStatus = prefs.getString('puasa_status_$key') ?? 'PENDING';
      _puasaTime = prefs.getString('puasa_time_$key') ?? '';
      _puasaReason = prefs.getString('puasa_reason_$key') ?? '';
      _puasaPerluQodho = prefs.getBool('puasa_perlu_qodho_$key') ?? false;

      _tarawihStatus = prefs.getString('tarawih_status_$key') ?? 'PENDING';
      _tarawihRakaat = prefs.getString('tarawih_rakaat_$key') ?? '';
      _tarawihReason = prefs.getString('tarawih_reason_$key') ?? '';
    });
  }

  KhgtYearRange _getKhgtRange(int gregorianYear) {
    return KhgtCalendarService.instance.getRangeForYear(
      _calendarMap,
      gregorianYear,
      offsetStart: _khgtOffsetStart,
      offsetSyawal: _khgtOffsetSyawal,
    );
  }

  /// Kartu Puasa muncul dari 1 Ramadhan hingga hari terakhir sebelum 1 Syawal
  bool get _showPuasaCard {
    if (_forceRamadhanTestMode) return true;
    final sel = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
    );
    final range = _getKhgtRange(sel.year);
    return !sel.isBefore(range.ramadhanStart) &&
        sel.isBefore(range.syawalStart);
  }

  /// Kartu Tarawih muncul mulai H-1 sebelum 1 Ramadhan (malam 1 Ramadhan)
  /// sampai H-2 sebelum 1 Syawal (malam 1 Syawal / hari terakhir puasa tidak ada Tarawih)
  bool get _showTarawihCard {
    if (_forceRamadhanTestMode) return true;
    final sel = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
    );
    final range = _getKhgtRange(sel.year);
    final tarawihFirstDay =
        range.ramadhanStart.subtract(const Duration(days: 1));
    final tarawihLastDay =
        range.syawalStart.subtract(const Duration(days: 2));
    return !sel.isBefore(tarawihFirstDay) && !sel.isAfter(tarawihLastDay);
  }

  /// Hitung mundur selalu dihitung dari HARI INI (DateTime.now()), tidak berubah saat user klik tanggal besok/lusa
  Map<String, dynamic> _getCountdownInfoFromToday() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final currentYearRange = _getKhgtRange(today.year);
    final int targetGregorianYear =
        today.isBefore(currentYearRange.ramadhanStart)
            ? today.year
            : today.year + 1;

    final targetRange = _getKhgtRange(targetGregorianYear);
    final nextStart = targetRange.ramadhanStart;
    final nextSyawal = targetRange.syawalStart;
    final daysLeft = nextStart.difference(today).inDays;

    return {
      'daysLeft': daysLeft < 0 ? 0 : daysLeft,
      'hijriYear': targetRange.hijriYear,
      'nextStart': nextStart,
      'nextSyawal': nextSyawal,
    };
  }

  Future<void> _savePuasa({
    required String status,
    required String time,
    required String reason,
    required bool perluQodho,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final key = _dateKey;

    await prefs.setString('puasa_status_$key', status);
    await prefs.setString('puasa_time_$key', time);
    await prefs.setString('puasa_reason_$key', reason);
    await prefs.setBool('puasa_perlu_qodho_$key', perluQodho);

    await _loadDailyStatuses();
  }

  Future<void> _saveTarawih({
    required String status,
    required String rakaat,
    required String reason,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final key = _dateKey;

    await prefs.setString('tarawih_status_$key', status);
    await prefs.setString('tarawih_rakaat_$key', rakaat);
    await prefs.setString('tarawih_reason_$key', reason);

    await _loadDailyStatuses();
  }

  Future<void> _showPuasaCustomReasonDialog() async {
    final controller = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _cardColor,
        title: Text(
          _isEn ? 'Reason for Not Fasting' : 'Alasan Tidak Puasa',
          style: TextStyle(color: _textColor, fontSize: 17),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: controller,
              style: TextStyle(color: _textColor),
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: _isEn
                    ? 'e.g., Sick, Traveling...'
                    : 'Contoh: Sakit, Safar, Musafir...',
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
              _isEn
                  ? 'Missed fasting will be automatically added to Qadha Tracker.'
                  : 'Puasa yang ditinggalkan akan otomatis masuk ke daftar Qadha.',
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
              final text = controller.text.trim().isEmpty
                  ? 'Uzur lainnya'
                  : controller.text.trim();
              await _savePuasa(
                status: 'TIDAK PUASA',
                time: '',
                reason: text,
                perluQodho: true,
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(_isEn ? 'Save' : 'Simpan'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleTidakPuasa() async {
    if (_userGender == 'pria') {
      await _showPuasaCustomReasonDialog();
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
                _isEn ? 'Why are you not fasting?' : 'Kenapa tidak berpuasa?',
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
                      ? 'Added to Qadha fasting list per fiqh rules'
                      : 'Masuk daftar Qadha puasa sesuai ketentuan fiqih',
                  style: TextStyle(color: _mutedTextColor, fontSize: 12),
                ),
                onTap: () async {
                  await _savePuasa(
                    status: 'TIDAK PUASA',
                    time: '',
                    reason: 'Haid',
                    perluQodho: true,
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
                      ? 'Sick, travel, etc. • Added to Qadha fasting list'
                      : 'Sakit, safar, dll • Masuk ke daftar Qadha puasa',
                  style: TextStyle(color: _mutedTextColor, fontSize: 12),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _showPuasaCustomReasonDialog();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleTarawihMelaksanakan() async {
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
                    ? 'How many Rakaat for Tarawih?'
                    : 'Berapa rakaat Sholat Tarawih?',
                style: TextStyle(
                  color: _textColor,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _isEn
                    ? 'Select completed rakaat count (including Witr):'
                    : 'Pilih jumlah rakaat yang dikerjakan (termasuk Witir):',
                style: TextStyle(color: _mutedTextColor, fontSize: 12),
              ),
              const SizedBox(height: 14),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.mosque_outlined, color: _tealAccent),
                title: Text(
                  '11 Rakaat',
                  style: TextStyle(
                    color: _textColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Text(
                  _isEn
                      ? '8 rakaat Tarawih + 3 rakaat Witr'
                      : '8 rakaat Tarawih + 3 rakaat Witir',
                  style: TextStyle(color: _mutedTextColor, fontSize: 12),
                ),
                onTap: () async {
                  await _saveTarawih(
                    status: 'DILAKSANAKAN',
                    rakaat: '11 Rakaat',
                    reason: '',
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.mosque_rounded, color: _goldAccent),
                title: Text(
                  '23 Rakaat',
                  style: TextStyle(
                    color: _textColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Text(
                  _isEn
                      ? '20 rakaat Tarawih + 3 rakaat Witr'
                      : '20 rakaat Tarawih + 3 rakaat Witir',
                  style: TextStyle(color: _mutedTextColor, fontSize: 12),
                ),
                onTap: () async {
                  await _saveTarawih(
                    status: 'DILAKSANAKAN',
                    rakaat: '23 Rakaat',
                    reason: '',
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

  Future<void> _handleTarawihTidak() async {
    final controller = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _cardColor,
        title: Text(
          _isEn ? 'Missed Tarawih Prayer' : 'Tidak Sholat Tarawih',
          style: TextStyle(color: _textColor, fontSize: 17),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: controller,
              style: TextStyle(color: _textColor),
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: _isEn
                    ? 'Optional note (e.g., Tired, Event)'
                    : 'Catatan opsional (misal: Lelah, Ada acara)',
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
              _isEn
                  ? 'Tarawih prayer is Sunnah, so it will not be added to Qadha.'
                  : 'Sholat Tarawih hukumnya sunnah sehingga tidak masuk daftar Qadha.',
              style: TextStyle(color: _subTextColor, fontSize: 12),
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
              final text = controller.text.trim().isEmpty
                  ? (_isEn ? 'Not performed' : 'Tidak melaksanakan')
                  : controller.text.trim();
              await _saveTarawih(
                status: 'TIDAK SHOLAT',
                rakaat: '',
                reason: text,
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(_isEn ? 'Save' : 'Simpan'),
          ),
        ],
      ),
    );
  }

  String _formatOffsetLabel(int offset) {
    if (offset == 0) return _isEn ? '0 Days (KHGT)' : '0 Hari (KHGT)';
    final unit = _isEn ? 'Days' : 'Hari';
    return offset > 0 ? '+$offset $unit' : '$offset $unit';
  }

  Widget _buildOffsetStepper({
    required String title,
    required String subtitle,
    required int currentOffset,
    required VoidCallback? onDecrement,
    required VoidCallback? onIncrement,
  }) {
    final disabledIcon = _isDark ? Colors.white24 : Colors.black26;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _innerSurfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: _textColor,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: TextStyle(color: _mutedTextColor, fontSize: 11),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                onPressed: onDecrement,
                icon: Icon(
                  Icons.remove_circle_outline,
                  color: onDecrement != null ? _tealAccent : disabledIcon,
                  size: 26,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  color: _cardColor,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _goldAccent),
                ),
                child: Text(
                  _formatOffsetLabel(currentOffset),
                  style: TextStyle(
                    color: _textColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                onPressed: onIncrement,
                icon: Icon(
                  Icons.add_circle_outline,
                  color: onIncrement != null ? _tealAccent : disabledIcon,
                  size: 26,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _showKalenderSettingSheet() async {
    bool tempTestMode = _forceRamadhanTestMode;
    int tempOffsetStart = _khgtOffsetStart;
    int tempOffsetSyawal = _khgtOffsetSyawal;

    await showModalBottomSheet(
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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _isEn
                      ? 'Ramadhan Calendar Settings'
                      : 'Pengaturan Kalender Ramadhan',
                  style: TextStyle(
                    color: _textColor,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: _tealAccent,
                  title: Text(
                    _isEn
                        ? 'Ramadhan Fasting Test Mode'
                        : 'Mode Tes Puasa Ramadhan',
                    style: TextStyle(color: _textColor, fontSize: 14),
                  ),
                  subtitle: Text(
                    _isEn
                        ? 'Show Fasting & Tarawih cards today for testing'
                        : 'Tampilkan kartu Puasa & Tarawih hari ini untuk pengujian tombol',
                    style: TextStyle(color: _mutedTextColor, fontSize: 11),
                  ),
                  value: tempTestMode,
                  onChanged: (val) => setSheetState(() => tempTestMode = val),
                ),
                Divider(color: _dividerColor, height: 20),
                Text(
                  _isEn
                      ? 'Separate Date Adjustment (KHGT vs Rukyatul Hilal)'
                      : 'Koreksi Tanggal Terpisah (KHGT vs Rukyatul Hilal)',
                  style: TextStyle(
                    color: _goldAccent,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                _buildOffsetStepper(
                  title: _isEn
                      ? '1 Ramadhan Adjustment (Start of Fasting)'
                      : 'Koreksi 1 Ramadhan (Awal Puasa)',
                  subtitle: _isEn
                      ? 'Shift -3 to +3 days from KHGT reference'
                      : 'Geser -3 hingga +3 hari dari acuan KHGT',
                  currentOffset: tempOffsetStart,
                  onDecrement: tempOffsetStart > -3
                      ? () => setSheetState(() => tempOffsetStart--)
                      : null,
                  onIncrement: tempOffsetStart < 3
                      ? () => setSheetState(() => tempOffsetStart++)
                      : null,
                ),
                const SizedBox(height: 10),
                _buildOffsetStepper(
                  title: _isEn
                      ? '1 Syawal Adjustment (Eid al-Fitr)'
                      : 'Koreksi 1 Syawal (Akhir Puasa / Idul Fitri)',
                  subtitle: _isEn
                      ? 'Shift -3 to +3 days from KHGT reference'
                      : 'Geser -3 hingga +3 hari dari acuan KHGT',
                  currentOffset: tempOffsetSyawal,
                  onDecrement: tempOffsetSyawal > -3
                      ? () => setSheetState(() => tempOffsetSyawal--)
                      : null,
                  onIncrement: tempOffsetSyawal < 3
                      ? () => setSheetState(() => tempOffsetSyawal++)
                      : null,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _tealAccent,
                    foregroundColor:
                        _isDark ? const Color(0xFF081C14) : Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () async {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool(
                        'ramadhan_force_test_mode', tempTestMode);
                    await prefs.setInt(
                        'ramadhan_khgt_offset_start', tempOffsetStart);
                    await prefs.setInt(
                        'ramadhan_khgt_offset_syawal', tempOffsetSyawal);
                    if (!mounted) return;
                    setState(() {
                      _forceRamadhanTestMode = tempTestMode;
                      _khgtOffsetStart = tempOffsetStart;
                      _khgtOffsetSyawal = tempOffsetSyawal;
                    });
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: Text(
                    _isEn ? 'Apply Settings' : 'Terapkan Pengaturan',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(
    bool isEn,
    Color textColor,
    Color goldAccent,
    Color tealAccent,
    Color cardColor,
  ) {
    final badgeText = _forceRamadhanTestMode
        ? (isEn ? 'Test Mode' : 'Mode Tes')
        : 'KHGT (${_khgtOffsetStart >= 0 ? '+$_khgtOffsetStart' : '$_khgtOffsetStart'} / ${_khgtOffsetSyawal >= 0 ? '+$_khgtOffsetSyawal' : '$_khgtOffsetSyawal'})';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(Icons.nightlight_round, color: goldAccent, size: 26),
              const SizedBox(width: 10),
              Text(
                isEn ? 'Ramadhan Fasting' : 'Puasa Ramadhan',
                style: TextStyle(
                  color: textColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 19,
                ),
              ),
            ],
          ),
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: _showKalenderSettingSheet,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: goldAccent),
              ),
              child: Row(
                children: [
                  Icon(Icons.tune_rounded, color: tealAccent, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    badgeText,
                    style: TextStyle(
                      color: tealAccent,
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

  Widget _buildWeeklyCalendar(
    bool isEn,
    bool isDark,
    Color cardColor,
    Color textColor,
    Color subTextColor,
    Color tealAccent,
    Color dividerColor,
  ) {
    final startOfWeek =
        _selectedDate.subtract(Duration(days: _selectedDate.weekday % 7));
    final now = DateTime.now();
    final isToday = _selectedDate.year == now.year &&
        _selectedDate.month == now.month &&
        _selectedDate.day == now.day;

    final dayLabels = isEn
        ? const ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat']
        : const ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab'];
    final dateHeader = isToday
        ? (isEn
            ? 'Today, ${DateFormat('d MMM').format(_selectedDate)}'
            : 'Hari ini, ${DateFormat('d MMM').format(_selectedDate)}')
        : '${dayLabels[_selectedDate.weekday % 7]}, ${DateFormat('d MMM').format(_selectedDate)}';

    final selectedTextColor = isDark ? const Color(0xFF081C14) : Colors.white;
    final disabledTextColor = isDark ? Colors.white24 : Colors.black26;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(16),
            border: isDark ? null : Border.all(color: dividerColor),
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
                  _loadDailyStatuses();
                },
                icon: Icon(Icons.chevron_left, color: textColor),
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
                                _loadDailyStatuses();
                              },
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? tealAccent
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
                                          : subTextColor),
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
                                          : textColor),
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
                  _loadDailyStatuses();
                },
                icon: Icon(Icons.chevron_right, color: textColor),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          dateHeader,
          style: TextStyle(
            color: textColor,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ],
    );
  }

  Widget _buildPuasaCard() {
    final isTerqodho = _puasaStatus == 'TERQODHO';
    final isConfirmed = _puasaStatus == 'DILAKSANAKAN' ||
        isTerqodho ||
        _puasaStatus == 'TIDAK PUASA';

    String badgeLabel;
    if (isTerqodho || _puasaStatus == 'DILAKSANAKAN') {
      badgeLabel = _isEn ? 'COMPLETED' : 'DILAKSANAKAN';
    } else if (_puasaStatus == 'TIDAK PUASA') {
      badgeLabel = _isEn ? 'NOT FASTING' : 'TIDAK PUASA';
    } else {
      badgeLabel = 'PENDING';
    }

    Color badgeBg;
    Color badgeText = _isDark ? const Color(0xFF081C14) : Colors.white;
    if (_puasaStatus == 'DILAKSANAKAN' ||
        _puasaStatus == 'PENDING' ||
        isTerqodho) {
      badgeBg = _tealAccent;
    } else {
      badgeBg = _goldAccent;
      badgeText = const Color(0xFF081C14);
    }

    String infoText;
    if (_puasaStatus == 'DILAKSANAKAN') {
      infoText = _isEn
          ? 'Performed Ramadhan fasting today'
          : 'Melaksanakan Puasa Ramadhan hari ini';
    } else if (isTerqodho) {
      if (_isEn) {
        infoText = _puasaTime.isNotEmpty
            ? 'Made up on $_puasaTime'
            : 'Fasting has been made up';
      } else {
        infoText = _puasaTime.isNotEmpty
            ? 'Terqodho pada $_puasaTime'
            : 'Puasa telah diqodho';
      }
    } else if (_puasaStatus == 'TIDAK PUASA') {
      if (_isEn) {
        infoText = _puasaPerluQodho
            ? 'Not fasting ($_puasaReason • Added to Qadha)'
            : 'Not fasting ($_puasaReason)';
      } else {
        infoText = _puasaPerluQodho
            ? 'Tidak puasa ($_puasaReason • Masuk daftar Qadha)'
            : 'Tidak puasa ($_puasaReason)';
      }
    } else {
      infoText = _isEn
          ? 'Obligatory fasting during the holy month of Ramadhan'
          : 'Ibadah wajib puasa bulan suci Ramadhan';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _goldAccent.withAlpha(_isDark ? 110 : 140)),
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
                child: Icon(Icons.nightlight_round, color: _goldAccent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isEn ? 'Ramadhan Fasting' : 'Puasa Ramadhan',
                      style: TextStyle(
                        color: _textColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _isEn ? 'Dawn until Maghrib' : 'Fajar hingga Maghrib',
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
            infoText,
            style: TextStyle(
              color: isTerqodho ? _goldAccent : _tealAccent,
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
                      side: BorderSide(
                        color: isConfirmed
                            ? const Color(0xFFE57373)
                            : _tealAccent,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () async {
                      if (isConfirmed) {
                        await _savePuasa(
                          status: 'PENDING',
                          time: '',
                          reason: '',
                          perluQodho: false,
                        );
                      } else {
                        await _savePuasa(
                          status: 'DILAKSANAKAN',
                          time: DateFormat('HH.mm').format(DateTime.now()),
                          reason: '',
                          perluQodho: false,
                        );
                      }
                    },
                    child: Text(
                      isConfirmed
                          ? (_isEn ? '↶ Undo' : '↶ Batalkan')
                          : (_isEn ? '✓ Fasting' : '✓ Puasa'),
                      style: TextStyle(
                        color: isConfirmed
                            ? const Color(0xFFD32F2F)
                            : _tealAccent,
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
                      backgroundColor: isTerqodho
                          ? _goldAccent.withAlpha(35)
                          : Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: isTerqodho ? null : _handleTidakPuasa,
                    child: Text(
                      isTerqodho
                          ? (_isEn ? '✓ Made Up' : '✓ Terqodho')
                          : (_isEn ? '✕ Not Fasting' : '✕ Tidak Puasa'),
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

  Widget _buildTarawihCard() {
    final isConfirmed = _tarawihStatus == 'DILAKSANAKAN' ||
        _tarawihStatus == 'TIDAK SHOLAT';

    String badgeLabel;
    if (_tarawihStatus == 'DILAKSANAKAN') {
      badgeLabel = _isEn ? 'COMPLETED' : 'DILAKSANAKAN';
    } else if (_tarawihStatus == 'TIDAK SHOLAT') {
      badgeLabel = _isEn ? 'NOT PRAYED' : 'TIDAK SHOLAT';
    } else {
      badgeLabel = 'PENDING';
    }

    final Color badgeBg =
        _tarawihStatus == 'TIDAK SHOLAT' ? _goldAccent : _tealAccent;
    final Color badgeText = _tarawihStatus == 'TIDAK SHOLAT'
        ? const Color(0xFF081C14)
        : (_isDark ? const Color(0xFF081C14) : Colors.white);

    String infoText;
    if (_tarawihStatus == 'DILAKSANAKAN') {
      infoText = _isEn
          ? 'Performed ($_tarawihRakaat)'
          : 'Dilaksanakan ($_tarawihRakaat)';
    } else if (_tarawihStatus == 'TIDAK SHOLAT') {
      infoText = _isEn
          ? 'Not performed ($_tarawihReason • No Qadha required)'
          : 'Tidak melaksanakan ($_tarawihReason • Tidak wajib qodho)';
    } else {
      infoText = _isEn
          ? 'Voluntary Ramadhan night prayer (11 or 23 rakaat)'
          : 'Sholat sunnah malam Ramadhan (11 atau 23 rakaat)';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _dividerColor),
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
                child: Icon(Icons.mosque_rounded, color: _tealAccent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isEn ? 'Tarawih Prayer' : 'Sholat Tarawih',
                      style: TextStyle(
                        color: _textColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _isEn ? 'After Isha Prayer' : 'Setelah Sholat Isya',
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
            infoText,
            style: TextStyle(
              color: _tealAccent,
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
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      side: BorderSide(
                        color: isConfirmed
                            ? const Color(0xFFE57373)
                            : _tealAccent,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () async {
                      if (isConfirmed) {
                        await _saveTarawih(
                          status: 'PENDING',
                          rakaat: '',
                          reason: '',
                        );
                      } else {
                        await _handleTarawihMelaksanakan();
                      }
                    },
                    child: Text(
                      isConfirmed
                          ? (_isEn ? '↶ Undo' : '↶ Batalkan')
                          : (_isEn ? '✓ Performed' : '✓ Melaksanakan'),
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
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      side: BorderSide(color: _goldAccent),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _handleTarawihTidak,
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

  Widget _buildCountdownCard() {
    final info = _getCountdownInfoFromToday();
    final int daysLeft = info['daysLeft'] as int;
    final int hijriYear = info['hijriYear'] as int;
    final DateTime nextStart = info['nextStart'] as DateTime;
    final DateTime nextSyawal = info['nextSyawal'] as DateTime;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _goldAccent.withAlpha(140)),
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
        children: [
          Icon(
            Icons.nightlight_round,
            size: 54,
            color: _goldAccent,
          ),
          const SizedBox(height: 14),
          Text(
            _isEn
                ? 'Countdown to Holy Ramadhan'
                : 'Menuju Bulan Suci Ramadhan',
            style: TextStyle(
              color: _subTextColor,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _isEn ? '$daysLeft Days Left' : '$daysLeft Hari Lagi',
            style: TextStyle(
              color: _tealAccent,
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _isEn
                ? 'Estimated 1 Ramadhan ${hijriYear}H: ${DateFormat('d MMMM yyyy').format(nextStart)}'
                : 'Perkiraan 1 Ramadhan ${hijriYear}H: ${DateFormat('d MMMM yyyy').format(nextStart)}',
            textAlign: TextAlign.center,
            style: TextStyle(color: _subTextColor, fontSize: 12),
          ),
          const SizedBox(height: 4),
          Text(
            _isEn
                ? 'Estimated 1 Syawal ${hijriYear}H: ${DateFormat('d MMMM yyyy').format(nextSyawal)}'
                : 'Perkiraan 1 Syawal ${hijriYear}H: ${DateFormat('d MMMM yyyy').format(nextSyawal)}',
            textAlign: TextAlign.center,
            style: TextStyle(color: _mutedTextColor, fontSize: 12),
          ),
          const SizedBox(height: 10),
          Text(
            _isOnlineKhgt
                ? (_isEn ? 'Source: KHGT (Online)' : 'Sumber: KHGT (Online)')
                : (_isEn
                    ? 'Source: KHGT (Local Reference)'
                    : 'Sumber: KHGT (Acuan Lokal)'),
            style: TextStyle(
              color: _isOnlineKhgt ? _tealAccent : _mutedTextColor,
              fontSize: 11,
            ),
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
            final isDark = themeMode == ThemeMode.dark;
            final isEn = lang == 'en';

            final bgColor =
                isDark ? const Color(0xFF081C14) : const Color(0xFFF3F7F5);
            final cardColor = isDark ? const Color(0xFF102D21) : Colors.white;
            final textColor = isDark ? Colors.white : const Color(0xFF081C14);
            final subTextColor = isDark ? Colors.white70 : Colors.black54;
            final tealAccent =
                isDark ? const Color(0xFF4FD1C5) : const Color(0xFF0F766E);
            final goldAccent =
                isDark ? const Color(0xFFD4AF37) : const Color(0xFFB48A1E);
            final dividerColor = isDark ? Colors.white12 : Colors.black12;

            final showPuasa = _showPuasaCard;
            final showTarawih = _showTarawihCard;

            return Scaffold(
              backgroundColor: bgColor,
              body: SafeArea(
                child: Column(
                  children: [
                    _buildHeader(
                      isEn,
                      textColor,
                      goldAccent,
                      tealAccent,
                      cardColor,
                    ),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                        children: [
                          _buildWeeklyCalendar(
                            isEn,
                            isDark,
                            cardColor,
                            textColor,
                            subTextColor,
                            tealAccent,
                            dividerColor,
                          ),
                          const SizedBox(height: 14),
                          if (showPuasa)
                            _buildPuasaCard()
                          else
                            _buildCountdownCard(),
                          if (showTarawih) _buildTarawihCard(),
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