import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class KhgtYearRange {
  final int gregorianYear;
  final int hijriYear;
  final DateTime ramadhanStart;
  final DateTime syawalStart;

  const KhgtYearRange({
    required this.gregorianYear,
    required this.hijriYear,
    required this.ramadhanStart,
    required this.syawalStart,
  });
}

class KhgtCalendarService {
  KhgtCalendarService._();
  static final KhgtCalendarService instance = KhgtCalendarService._();

  static const String _remoteJsonUrl =
      'https://raw.githubusercontent.com/angkaskyyy/prayer_reminder/main/khgt_calendar.json';

  static const String _cachePrefsKey = 'khgt_calendar_remote_cache_v1';
  static const String _sourcePrefsKey = 'khgt_calendar_is_online_v1';

  static final Map<int, KhgtYearRange> _builtInFallback = {
    2025: KhgtYearRange(
      gregorianYear: 2025,
      hijriYear: 1446,
      ramadhanStart: DateTime(2025, 3, 1),
      syawalStart: DateTime(2025, 3, 30),
    ),
    2026: KhgtYearRange(
      gregorianYear: 2026,
      hijriYear: 1447,
      ramadhanStart: DateTime(2026, 2, 18),
      syawalStart: DateTime(2026, 3, 20),
    ),
    2027: KhgtYearRange(
      gregorianYear: 2027,
      hijriYear: 1448,
      ramadhanStart: DateTime(2027, 2, 8),
      syawalStart: DateTime(2027, 3, 9),
    ),
    2028: KhgtYearRange(
      gregorianYear: 2028,
      hijriYear: 1449,
      ramadhanStart: DateTime(2028, 1, 28),
      syawalStart: DateTime(2028, 2, 26),
    ),
    2029: KhgtYearRange(
      gregorianYear: 2029,
      hijriYear: 1450,
      ramadhanStart: DateTime(2029, 1, 16),
      syawalStart: DateTime(2029, 2, 15),
    ),
    2030: KhgtYearRange(
      gregorianYear: 2030,
      hijriYear: 1451,
      ramadhanStart: DateTime(2030, 1, 5),
      syawalStart: DateTime(2030, 2, 4),
    ),
  };

  Future<bool> syncFromOnline() async {
    try {
      final response = await http
          .get(Uri.parse(_remoteJsonUrl))
          .timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic> && decoded['years'] is Map) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_cachePrefsKey, response.body);
          await prefs.setBool(_sourcePrefsKey, true);
          return true;
        }
      }
    } catch (e) {
      debugPrint('KhgtCalendarService offline/fallback: $e');
    }
    return false;
  }

  Future<Map<int, KhgtYearRange>> loadCalendarMap() async {

    final result = Map<int, KhgtYearRange>.from(_builtInFallback);
    final prefs = await SharedPreferences.getInstance();
    final cachedStr = prefs.getString(_cachePrefsKey);

    if (cachedStr != null && cachedStr.isNotEmpty) {
      try {
        final decoded = jsonDecode(cachedStr) as Map<String, dynamic>;
        final yearsMap = decoded['years'] as Map<String, dynamic>?;
        if (yearsMap != null) {
          for (final entry in yearsMap.entries) {
            final yearInt = int.tryParse(entry.key);
            final val = entry.value;
            if (yearInt != null && val is Map<String, dynamic>) {
              final startStr = val['ramadhan_start']?.toString();
              final syawalStr = val['syawal_start']?.toString();
              final hijriInt =
                  (val['hijri_year'] as num?)?.toInt() ?? (yearInt - 579);

              if (startStr != null && syawalStr != null) {
                final parsedStart = DateTime.parse(startStr);
                final parsedSyawal = DateTime.parse(syawalStr);
                result[yearInt] = KhgtYearRange(
                  gregorianYear: yearInt,
                  hijriYear: hijriInt,
                  ramadhanStart: DateTime(
                    parsedStart.year,
                    parsedStart.month,
                    parsedStart.day,
                  ),
                  syawalStart: DateTime(
                    parsedSyawal.year,
                    parsedSyawal.month,
                    parsedSyawal.day,
                  ),
                );
              }
            }
          }
        }
      } catch (e) {
        debugPrint('Error parsing cached KHGT JSON: $e');
      }
    }

    return result;
  }

  Future<bool> isUsingOnlineData() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_sourcePrefsKey) ?? false;
  }

  KhgtYearRange getRangeForYear(
    Map<int, KhgtYearRange> calendarMap,
    int gregorianYear, {
    int offsetStart = 0,
    int offsetSyawal = 0,
  }) {
    final base = calendarMap[gregorianYear] ??
        KhgtYearRange(
          gregorianYear: gregorianYear,
          hijriYear: gregorianYear - 579,
          ramadhanStart: DateTime(gregorianYear, 2, 18),
          syawalStart: DateTime(gregorianYear, 3, 20),
        );

    return KhgtYearRange(
      gregorianYear: base.gregorianYear,
      hijriYear: base.hijriYear,
      ramadhanStart: base.ramadhanStart.add(Duration(days: offsetStart)),
      syawalStart: base.syawalStart.add(Duration(days: offsetSyawal)),
    );
  }
}
