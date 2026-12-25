import 'dart:convert';
import 'package:adhan/adhan.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

typedef JsonMap = Map<String, dynamic>;

class HybridPrayerTimes {
  final DateTime fajr;
  final DateTime sunrise;
  final DateTime dhuhr;
  final DateTime asr;
  final DateTime maghrib;
  final DateTime isha;
  final bool isOnlineKemenag;

  const HybridPrayerTimes({
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
    required this.isOnlineKemenag,
  });
}

class PrayerService {
  /// Menyingkat "Kabupaten ..." menjadi "Kab. ..." secara konsisten
  static String formatCityDisplayName(String rawCity) {
    final trimmed = rawCity.trim();
    if (trimmed.isEmpty) return 'Kab. Kediri';
    return trimmed.replaceFirst(
      RegExp(r'^kabupaten\s+', caseSensitive: false),
      'Kab. ',
    );
  }

  static Future<HybridPrayerTimes> getPrayerTimes({
    required double latitude,
    required double longitude,
    required DateTime date,
    String? cityName,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final rawCity = cityName ?? prefs.getString('city_name') ?? 'Kab. Kediri';
    final resolvedCity = formatCityDisplayName(rawCity);

    final dateKey = DateFormat('yyyy-MM-dd').format(date);
    final cleanCity = resolvedCity
        .replaceFirst(RegExp(r'^(kab\.|kabupaten|kota)\s+', caseSensitive: false), '')
        .trim()
        .toLowerCase();
    final cacheKey = 'kemenag_cache_${cleanCity}_$dateKey';

    final cachedJson = prefs.getString(cacheKey);
    if (cachedJson != null) {
      final decoded = JsonMap.from(jsonDecode(cachedJson) as Map);
      final parsed = _parseKemenagJson(decoded, date);
      if (parsed != null) return parsed;
    }

    // 1. Coba API MyQuran (Data Resmi Kemenag RI)
    try {
      String? kotaId = prefs.getString('myquran_id_$cleanCity');
      if (kotaId == null) {
        final searchUri = Uri.parse(
          'https://api.myquran.com/v2/sholat/kota/cari/${Uri.encodeComponent(cleanCity)}',
        );
        final searchRes =
            await http.get(searchUri).timeout(const Duration(seconds: 8));
        if (searchRes.statusCode == 200) {
          final searchBody = JsonMap.from(jsonDecode(searchRes.body) as Map);
          final list = searchBody['data'] as List<dynamic>?;
          if (list != null && list.isNotEmpty) {
            final isKab =
                resolvedCity.toLowerCase().startsWith('kab.');
            final matched = list.firstWhere(
              (e) {
                final lokasi = e['lokasi'].toString().toUpperCase();
                return isKab
                    ? lokasi.startsWith('KAB.')
                    : lokasi.startsWith('KOTA ');
              },
              orElse: () => list.first,
            );
            kotaId = matched['id'].toString();
            await prefs.setString('myquran_id_$cleanCity', kotaId);
          }
        }
      }

      if (kotaId != null) {
        final formattedPathDate = DateFormat('yyyy/MM/dd').format(date);
        final jadwalUri = Uri.parse(
          'https://api.myquran.com/v2/sholat/jadwal/$kotaId/$formattedPathDate',
        );
        final jadwalRes =
            await http.get(jadwalUri).timeout(const Duration(seconds: 8));
        if (jadwalRes.statusCode == 200) {
          final jadwalBody = JsonMap.from(jsonDecode(jadwalRes.body) as Map);
          final dataObj = jadwalBody['data'];
          if (dataObj is Map && dataObj['jadwal'] is Map) {
            final jadwalData = JsonMap.from(dataObj['jadwal'] as Map);
            await prefs.setString(cacheKey, jsonEncode(jadwalData));
            final parsed = _parseKemenagJson(jadwalData, date);
            if (parsed != null) return parsed;
          }
        }
      }
    } catch (_) {}

    // 2. Cadangan Online: API Aladhan dengan parameter Kemenag RI (method=20)
    try {
      final aladhanDate = DateFormat('dd-MM-yyyy').format(date);
      final aladhanUri = Uri.parse(
        'https://api.aladhan.com/v1/timings/$aladhanDate?latitude=$latitude&longitude=$longitude&method=20',
      );
      final aladhanRes =
          await http.get(aladhanUri).timeout(const Duration(seconds: 8));
      if (aladhanRes.statusCode == 200) {
        final body = JsonMap.from(jsonDecode(aladhanRes.body) as Map);
        final data = body['data'];
        if (data is Map && data['timings'] is Map) {
          final timings = JsonMap.from(data['timings'] as Map);
          final mappedKemenag = <String, dynamic>{
            'subuh': _stripTimezone(timings['Fajr']?.toString()),
            'terbit': _stripTimezone(timings['Sunrise']?.toString()),
            'dzuhur': _stripTimezone(timings['Dhuhr']?.toString()),
            'ashar': _stripTimezone(timings['Asr']?.toString()),
            'maghrib': _stripTimezone(timings['Maghrib']?.toString()),
            'isya': _stripTimezone(timings['Isha']?.toString()),
          };
          await prefs.setString(cacheKey, jsonEncode(mappedKemenag));
          final parsed = _parseKemenagJson(mappedKemenag, date);
          if (parsed != null) return parsed;
        }
      }
    } catch (_) {}

    // 3. Fallback terakhir jika benar-benar tidak ada koneksi internet (Offline)
    final coordinates = Coordinates(latitude, longitude);
    final params = CalculationMethod.singapore.getParameters();
    params.fajrAngle = 20.0;
    params.ishaAngle = 18.0;
    params.madhab = Madhab.shafi;

    final local = PrayerTimes(coordinates, DateComponents.from(date), params);
    return HybridPrayerTimes(
      fajr: local.fajr,
      sunrise: local.sunrise,
      dhuhr: local.dhuhr,
      asr: local.asr,
      maghrib: local.maghrib,
      isha: local.isha,
      isOnlineKemenag: false,
    );
  }

  static String? _stripTimezone(String? raw) {
    if (raw == null) return null;
    return raw.split(' ').first.trim();
  }

  static HybridPrayerTimes? _parseKemenagJson(
    JsonMap j,
    DateTime date,
  ) {
    DateTime? parseHm(String? hm) {
      if (hm == null || !hm.contains(':')) return null;
      final parts = hm.split(':');
      final h = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      if (h == null || m == null) return null;
      return DateTime(date.year, date.month, date.day, h, m);
    }

    final subuh = parseHm(j['subuh']?.toString());
    final terbit = parseHm(j['terbit']?.toString());
    final dzuhur = parseHm(j['dzuhur']?.toString());
    final ashar = parseHm(j['ashar']?.toString());
    final maghrib = parseHm(j['maghrib']?.toString());
    final isya = parseHm(j['isya']?.toString());

    if (subuh == null ||
        terbit == null ||
        dzuhur == null ||
        ashar == null ||
        maghrib == null ||
        isya == null) {
      return null;
    }

    return HybridPrayerTimes(
      fajr: subuh,
      sunrise: terbit,
      dhuhr: dzuhur,
      asr: ashar,
      maghrib: maghrib,
      isha: isya,
      isOnlineKemenag: true,
    );
  }

  static Future<void> saveLocation(
      String cityName, double lat, double lon, bool isAuto) async {
    final prefs = await SharedPreferences.getInstance();
    final formatted = formatCityDisplayName(cityName);
    await prefs.setString('city_name', formatted);
    await prefs.setDouble('latitude', lat);
    await prefs.setDouble('longitude', lon);
    await prefs.setBool('is_auto_gps', isAuto);
  }

  static Future<JsonMap> getLocation() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('city_name') ?? 'Kab. Kediri';
    return {
      'city_name': formatCityDisplayName(raw),
      'latitude': prefs.getDouble('latitude') ?? -7.8167,
      'longitude': prefs.getDouble('longitude') ?? 112.0114,
      'is_auto_gps': prefs.getBool('is_auto_gps') ?? false,
    };
  }

  static Future<void> savePrayerStatus(DateTime date, String prayerName,
      String status, String time, String reason, bool perluQodho) async {
    final prefs = await SharedPreferences.getInstance();
    final dateKey = DateFormat('yyyy-MM-dd').format(date);
    await prefs.setString('status_${dateKey}_$prayerName', status);
    await prefs.setString('time_${dateKey}_$prayerName', time);
    await prefs.setString('reason_${dateKey}_$prayerName', reason);
    await prefs.setBool('perlu_qodho_${dateKey}_$prayerName', perluQodho);
  }

  static Future<JsonMap> getPrayerStatus(
      DateTime date, String prayerName) async {
    final prefs = await SharedPreferences.getInstance();
    final dateKey = DateFormat('yyyy-MM-dd').format(date);
    return {
      'status': prefs.getString('status_${dateKey}_$prayerName') ?? 'PENDING',
      'time': prefs.getString('time_${dateKey}_$prayerName') ?? '',
      'reason': prefs.getString('reason_${dateKey}_$prayerName') ?? '',
      'perlu_qodho':
          prefs.getBool('perlu_qodho_${dateKey}_$prayerName') ?? false,
    };
  }
}