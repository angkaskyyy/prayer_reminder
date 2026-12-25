import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:prayer_reminder/services/khgt_calendar_service.dart';
import 'package:prayer_reminder/services/prayer_service.dart';

class _QadhaItem {
  final String category; // 'sholat' atau 'puasa'
  final String dateStr;
  final String prayerKey; // 'Subuh', 'Dzuhur', 'Ashar', 'Maghrib', 'Isya', atau 'Puasa'
  final String reasonKey;

  const _QadhaItem({
    required this.category,
    required this.dateStr,
    required this.prayerKey,
    required this.reasonKey,
  });
}

class QadhaTab extends StatefulWidget {
  final bool isDark;
  final String language;

  const QadhaTab({
    super.key,
    required this.isDark,
    required this.language,
  });

  @override
  State<QadhaTab> createState() => _QadhaTabState();
}

class _QadhaTabState extends State<QadhaTab> {
  final List<_QadhaItem> _sholatQadhaList = [];
  final List<_QadhaItem> _puasaQadhaList = [];
  DateTime _firstInstallDate = DateTime.now();
  bool _isLoading = true;

  bool get _isEn => widget.language == 'en';
  bool get _isDark => widget.isDark;

  Color get _bgColor =>
      _isDark ? const Color(0xFF081C14) : const Color(0xFFF3F7F5);
  Color get _cardColor => _isDark ? const Color(0xFF102D21) : Colors.white;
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
    _loadQadhaList();
  }

  String _localizedItemTitle(_QadhaItem item) {
    if (item.category == 'puasa') {
      return _isEn ? 'Ramadhan Fasting' : 'Puasa Ramadhan';
    }
    if (!_isEn) return 'Sholat ${item.prayerKey}';
    switch (item.prayerKey) {
      case 'Subuh':
        return 'Fajr Prayer';
      case 'Dzuhur':
        return 'Dhuhr Prayer';
      case 'Ashar':
        return 'Asr Prayer';
      case 'Maghrib':
        return 'Maghrib Prayer';
      case 'Isya':
        return 'Isha Prayer';
      default:
        return '${item.prayerKey} Prayer';
    }
  }

  String _localizedReason(String rawReason) {
    if (!_isEn) return rawReason;
    switch (rawReason) {
      case 'Terlewat (Belum dikerjakan)':
        return 'Missed (Not performed yet)';
      case 'Terlewat (Belum konfirmasi puasa)':
        return 'Missed (Fasting not confirmed)';
      case 'Uzur lainnya':
        return 'Other valid excuse';
      case 'Tidak berpuasa':
        return 'Did not fast';
      case 'Uzur':
        return 'Valid excuse';
      case 'Uzur puasa':
        return 'Fasting excuse';
      default:
        return rawReason;
    }
  }

  DateTime _endTimeFor(String prayerName, HybridPrayerTimes times) {
    switch (prayerName) {
      case 'Subuh':
        return times.sunrise;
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

  bool _isDateInKhgtRamadhan(
    DateTime date,
    Map<int, KhgtYearRange> calendarMap,
    int offsetStart,
    int offsetSyawal,
  ) {
    final dayOnly = DateTime(date.year, date.month, date.day);
    final range = KhgtCalendarService.instance.getRangeForYear(
      calendarMap,
      dayOnly.year,
      offsetStart: offsetStart,
      offsetSyawal: offsetSyawal,
    );
    return !dayOnly.isBefore(range.ramadhanStart) &&
        dayOnly.isBefore(range.syawalStart);
  }

  Future<void> _loadQadhaList() async {
    setState(() => _isLoading = true);
    final prefs = await SharedPreferences.getInstance();
    final locData = await PrayerService.getLocation();
    final cityName = (locData['city_name'] ?? 'Kab. Kediri').toString();
    final lat = (locData['latitude'] as num?)?.toDouble() ?? -7.8167;
    final lon = (locData['longitude'] as num?)?.toDouble() ?? 112.0114;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final installStr = prefs.getString('first_install_date');
    final installDate =
        installStr != null ? DateTime.parse(installStr) : today;
    _firstInstallDate = installDate;

    final int offsetStart = prefs.getInt('ramadhan_khgt_offset_start') ?? 0;
    final int offsetSyawal = prefs.getInt('ramadhan_khgt_offset_syawal') ?? 0;
    final calendarMap = await KhgtCalendarService.instance.loadCalendarMap();

    final List<_QadhaItem> sholatItems = [];
    final List<_QadhaItem> puasaItems = [];
    final Set<String> addedPrayerKeys = {};
    final Set<String> addedPuasaDates = {};

    const mandatoryPrayers = ['Subuh', 'Dzuhur', 'Ashar', 'Maghrib', 'Isya'];
    DateTime cursor =
        DateTime(installDate.year, installDate.month, installDate.day);

    while (!cursor.isAfter(today)) {
      final dateStr = DateFormat('yyyy-MM-dd').format(cursor);
      final times = await PrayerService.getPrayerTimes(
        latitude: lat,
        longitude: lon,
        date: cursor,
        cityName: cityName,
      );

      // 1. Cek Sholat Wajib yang terlewat / tidak dikerjakan (selain haid)
      for (final prayerName in mandatoryPrayers) {
        final statusData =
            await PrayerService.getPrayerStatus(cursor, prayerName);
        final status = (statusData['status'] ?? 'PENDING').toString();
        final reason = (statusData['reason'] ?? '').toString();
        final bool perluQodho = (statusData['perlu_qodho'] as bool?) ?? false;
        final endTime = _endTimeFor(prayerName, times);

        final isPastDeadline =
            cursor.isBefore(today) || now.isAfter(endTime);

        if (status == 'PENDING' && isPastDeadline) {
          addedPrayerKeys.add('${dateStr}_$prayerName');
          sholatItems.add(
            _QadhaItem(
              category: 'sholat',
              dateStr: dateStr,
              prayerKey: prayerName,
              reasonKey: 'Terlewat (Belum dikerjakan)',
            ),
          );
        } else if (status == 'TIDAK SHOLAT' && perluQodho) {
          addedPrayerKeys.add('${dateStr}_$prayerName');
          sholatItems.add(
            _QadhaItem(
              category: 'sholat',
              dateStr: dateStr,
              prayerKey: prayerName,
              reasonKey: reason.isEmpty ? 'Uzur lainnya' : reason,
            ),
          );
        }
      }

      // 2. Cek Puasa Ramadhan (jika ditekan Tidak Puasa atau hari Ramadhan lampau terlewat)
      final puasaStatus =
          prefs.getString('puasa_status_$dateStr') ?? 'PENDING';
      final puasaReason = prefs.getString('puasa_reason_$dateStr') ?? '';
      final bool isActualKhgtRamadhan = _isDateInKhgtRamadhan(
        cursor,
        calendarMap,
        offsetStart,
        offsetSyawal,
      );

      if (puasaStatus == 'TIDAK PUASA') {
        addedPuasaDates.add(dateStr);
        puasaItems.add(
          _QadhaItem(
            category: 'puasa',
            dateStr: dateStr,
            prayerKey: 'Puasa',
            reasonKey: puasaReason.isEmpty ? 'Tidak berpuasa' : puasaReason,
          ),
        );
      } else if (isActualKhgtRamadhan &&
          puasaStatus == 'PENDING' &&
          cursor.isBefore(today)) {
        addedPuasaDates.add(dateStr);
        puasaItems.add(
          _QadhaItem(
            category: 'puasa',
            dateStr: dateStr,
            prayerKey: 'Puasa',
            reasonKey: 'Terlewat (Belum konfirmasi puasa)',
          ),
        );
      }

      cursor = cursor.add(const Duration(days: 1));
    }

    // 3. Cek entri perlu_qodho_ sholat wajib lainnya
    for (final key in prefs.getKeys()) {
      if (key.startsWith('perlu_qodho_') && (prefs.getBool(key) ?? false)) {
        final remainder = key.replaceFirst('perlu_qodho_', '');
        if (addedPrayerKeys.contains(remainder)) continue;
        final splitIdx = remainder.indexOf('_');
        if (splitIdx == -1) continue;

        final dateStr = remainder.substring(0, splitIdx);
        final prayerName = remainder.substring(splitIdx + 1);
        final status =
            prefs.getString('status_${dateStr}_$prayerName') ?? 'TIDAK SHOLAT';
        final reason =
            prefs.getString('reason_${dateStr}_$prayerName') ?? 'Uzur';

        if (status == 'TIDAK SHOLAT') {
          sholatItems.add(
            _QadhaItem(
              category: 'sholat',
              dateStr: dateStr,
              prayerKey: prayerName,
              reasonKey: reason,
            ),
          );
        }
      }
    }

    // 4. Cek seluruh catatan puasa_perlu_qodho_ (termasuk saat Mode Tes)
    for (final key in prefs.getKeys()) {
      if (key.startsWith('puasa_perlu_qodho_') &&
          (prefs.getBool(key) ?? false)) {
        final dateStr = key.replaceFirst('puasa_perlu_qodho_', '');
        if (addedPuasaDates.contains(dateStr)) continue;
        final status =
            prefs.getString('puasa_status_$dateStr') ?? 'TIDAK PUASA';
        final reason =
            prefs.getString('puasa_reason_$dateStr') ?? 'Uzur puasa';

        if (status == 'TIDAK PUASA') {
          puasaItems.add(
            _QadhaItem(
              category: 'puasa',
              dateStr: dateStr,
              prayerKey: 'Puasa',
              reasonKey: reason,
            ),
          );
        }
      }
    }

    sholatItems.sort((a, b) => b.dateStr.compareTo(a.dateStr));
    puasaItems.sort((a, b) => b.dateStr.compareTo(a.dateStr));

    if (!mounted) return;
    setState(() {
      _sholatQadhaList
        ..clear()
        ..addAll(sholatItems);
      _puasaQadhaList
        ..clear()
        ..addAll(puasaItems);
      _isLoading = false;
    });
  }

  Future<void> _showQodhoOptionSheet(_QadhaItem item) async {
    final now = DateTime.now();
    final itemTitle = _localizedItemTitle(item);
    final nowStamp = item.category == 'puasa'
        ? DateFormat('d MMM yyyy').format(now)
        : (_isEn
            ? '${DateFormat('d MMM yyyy').format(now)} at ${DateFormat('HH.mm').format(now)}'
            : '${DateFormat('d MMM yyyy').format(now)} pukul ${DateFormat('HH.mm').format(now)}');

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
                    ? 'Make Up $itemTitle (${item.dateStr})'
                    : 'Qodho $itemTitle (${item.dateStr})',
                style: TextStyle(
                  color: _textColor,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _isEn
                    ? 'Select when you made it up:'
                    : 'Pilih waktu pelaksanaan qodho:',
                style: TextStyle(color: _mutedTextColor, fontSize: 12),
              ),
              const SizedBox(height: 14),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading:
                    Icon(Icons.check_circle_outline, color: _tealAccent),
                title: Text(
                  _isEn
                      ? 'Make up now ($nowStamp)'
                      : 'Qodho sekarang ($nowStamp)',
                  style: TextStyle(color: _textColor),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  await _saveQodhoExecution(item, nowStamp);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.event_available, color: _goldAccent),
                title: Text(
                  item.category == 'puasa'
                      ? (_isEn ? 'Choose specific date' : 'Pilih tanggal spesifik')
                      : (_isEn
                          ? 'Choose specific date & time'
                          : 'Pilih jam dan tanggal spesifik'),
                  style: TextStyle(color: _textColor),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  final originalDate = DateTime.parse(item.dateStr);
                  final pickedDate = await showDatePicker(
                    context: context,
                    initialDate: DateTime.now(),
                    firstDate: originalDate.isBefore(_firstInstallDate)
                        ? originalDate
                        : _firstInstallDate,
                    lastDate: DateTime.now(),
                  );
                  if (pickedDate == null || !mounted) return;

                  if (item.category == 'puasa') {
                    final dateStamp =
                        DateFormat('d MMM yyyy').format(pickedDate);
                    await _saveQodhoExecution(item, dateStamp);
                  } else {
                    final pickedTime = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.now(),
                    );
                    if (pickedTime == null || !mounted) return;

                    final jamStr =
                        '${pickedTime.hour.toString().padLeft(2, '0')}.${pickedTime.minute.toString().padLeft(2, '0')}';
                    final customStamp = _isEn
                        ? '${DateFormat('d MMM yyyy').format(pickedDate)} at $jamStr'
                        : '${DateFormat('d MMM yyyy').format(pickedDate)} pukul $jamStr';

                    await _saveQodhoExecution(item, customStamp);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _saveQodhoExecution(
      _QadhaItem item, String qodhoTimeStamp) async {
    if (item.category == 'puasa') {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('puasa_status_${item.dateStr}', 'TERQODHO');
      await prefs.setString('puasa_time_${item.dateStr}', qodhoTimeStamp);
      await prefs.setBool('puasa_perlu_qodho_${item.dateStr}', false);
    } else {
      final parsedDate = DateTime.parse(item.dateStr);
      await PrayerService.savePrayerStatus(
        parsedDate,
        item.prayerKey,
        'TERQODHO',
        qodhoTimeStamp,
        item.reasonKey,
        false,
      );
    }

    await _loadQadhaList();

    if (!mounted) return;
    final itemTitle = _localizedItemTitle(item);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isEn
              ? '$itemTitle (${item.dateStr}) marked as Made Up on $qodhoTimeStamp'
              : '$itemTitle (${item.dateStr}) tercatat Terqodho pada $qodhoTimeStamp',
        ),
      ),
    );
  }

  Widget _buildSectionHeader({
    required IconData icon,
    required Color iconColor,
    required String title,
    required int count,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 18),
          const SizedBox(width: 8),
          Text(
            title,
            style: TextStyle(
              color: _textColor,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: _cardColor,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: iconColor.withAlpha(140)),
            ),
            child: Text(
              '$count',
              style: TextStyle(
                color: iconColor,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptySectionNote(String message) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _isDark ? _cardColor.withAlpha(150) : _cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _dividerColor),
      ),
      child: Row(
        children: [
          Icon(Icons.check_circle_outline, color: _tealAccent, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: _mutedTextColor, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQadhaCard(_QadhaItem item) {
    final isPuasa = item.category == 'puasa';
    final itemTitle = _localizedItemTitle(item);
    final reasonText = _localizedReason(item.reasonKey);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _goldAccent.withAlpha(_isDark ? 90 : 120),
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
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      isPuasa ? Icons.nightlight_round : Icons.access_time,
                      size: 16,
                      color: isPuasa ? _goldAccent : _tealAccent,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      itemTitle,
                      style: TextStyle(
                        color: _textColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  _isEn
                      ? 'Date: ${item.dateStr}'
                      : 'Tanggal: ${item.dateStr}',
                  style: TextStyle(
                    color: _subTextColor,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _isEn ? 'Reason: $reasonText' : 'Keterangan: $reasonText',
                  style: TextStyle(
                    color: _goldAccent,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _tealAccent,
              foregroundColor:
                  _isDark ? const Color(0xFF081C14) : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => _showQodhoOptionSheet(item),
            child: Text(
              _isEn ? 'Make Up Now' : 'Qodho Sekarang',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isAllEmpty =
        _sholatQadhaList.isEmpty && _puasaQadhaList.isEmpty;

    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _isEn ? 'Qadha Tracker' : 'Daftar Qadha',
                    style: TextStyle(
                      color: _textColor,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    onPressed: _loadQadhaList,
                    icon: Icon(Icons.refresh, color: _tealAccent),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                _isEn
                    ? 'Track missed obligatory prayers and Ramadhan fasting obligations.'
                    : 'Mencatat tanggungan Qadha Sholat Wajib dan Puasa Ramadhan.',
                style: TextStyle(color: _subTextColor, fontSize: 12),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : isAllEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.check_circle_outline,
                                  size: 56,
                                  color: _tealAccent,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  _isEn
                                      ? 'Alhamdulillah, you have no remaining prayer or fasting Qadha obligations.'
                                      : 'Alhamdulillah, tidak ada tanggungan Qadha sholat maupun puasa.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: _subTextColor,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                          children: [
                            // Bagian 1: Qadha Sholat Wajib
                            _buildSectionHeader(
                              icon: Icons.mosque_rounded,
                              iconColor: _tealAccent,
                              title: _isEn
                                  ? 'Obligatory Prayer Qadha'
                                  : 'Qadha Sholat Wajib',
                              count: _sholatQadhaList.length,
                            ),
                            if (_sholatQadhaList.isEmpty)
                              _buildEmptySectionNote(_isEn
                                  ? 'No obligatory prayer Qadha remaining.'
                                  : 'Tidak ada tanggungan Qadha sholat wajib.')
                            else
                              ..._sholatQadhaList.map(_buildQadhaCard),

                            Divider(color: _dividerColor, height: 24),

                            // Bagian 2: Qadha Puasa Ramadhan
                            _buildSectionHeader(
                              icon: Icons.nightlight_round,
                              iconColor: _goldAccent,
                              title: _isEn
                                  ? 'Ramadhan Fasting Qadha'
                                  : 'Qadha Puasa Ramadhan',
                              count: _puasaQadhaList.length,
                            ),
                            if (_puasaQadhaList.isEmpty)
                              _buildEmptySectionNote(_isEn
                                  ? 'No Ramadhan fasting Qadha remaining.'
                                  : 'Tidak ada tanggungan Qadha puasa Ramadhan.')
                            else
                              ..._puasaQadhaList.map(_buildQadhaCard),
                          ],
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
