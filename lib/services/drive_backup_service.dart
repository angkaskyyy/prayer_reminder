import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:prayer_reminder/services/notif_service.dart';

class DriveUser {
  final String email;
  DriveUser({required this.email});
}

class DriveBackupService extends ChangeNotifier {
  DriveBackupService._();
  static final DriveBackupService instance = DriveBackupService._();

  static const String _backupFileName = 'prayer_reminder_backup.json';

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['https://www.googleapis.com/auth/drive.appdata'],
  );

  DriveUser? _currentUser;
  DriveUser? get currentUser => _currentUser;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _lastBackupTime;
  String? get lastBackupTime => _lastBackupTime;

  Future<void> signInSilently() async {
    _isLoading = true;
    notifyListeners();
    try {
      final account = await _googleSignIn.signInSilently();
      if (account != null) {
        _currentUser = DriveUser(email: account.email);
      } else {
        _currentUser = null;
      }
    } catch (e) {
      debugPrint('Error in signInSilently: $e');
      _currentUser = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> signIn() async {
    _isLoading = true;
    notifyListeners();
    try {
      final GoogleSignInAccount? account = await _googleSignIn.signIn();
      if (account == null) {
        _isLoading = false;
        notifyListeners();
        return false;
      }

      _currentUser = DriveUser(email: account.email);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error in signIn: $e');
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> signOut() async {
    _isLoading = true;
    notifyListeners();
    try {
      await _googleSignIn.signOut();
      _currentUser = null;
      _lastBackupTime = null;
    } catch (e) {
      debugPrint('Error in signOut: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<drive.DriveApi> _getDriveApi() async {
    final httpClient = await _googleSignIn.authenticatedClient();
    if (httpClient == null) {
      throw Exception(
        'Failed to obtain authenticated HTTP client from Google Sign-In.',
      );
    }
    return drive.DriveApi(httpClient);
  }

  /// Mengekspor seluruh data SharedPreferences (status sholat, puasa, tarawih,
  /// qadha, lokasi, profil, dan pengaturan aplikasi) ke Google Drive appDataFolder.
  Future<void> backupData() async {
    _isLoading = true;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      final Map<String, dynamic> prefsData = {};

      for (final key in prefs.getKeys()) {
        final value = prefs.get(key);
        if (value is String ||
            value is int ||
            value is double ||
            value is bool ||
            value is List<String>) {
          prefsData[key] = value;
        }
      }

      final backupMap = {
        'app': 'prayer_reminder',
        'version': 1,
        'timestamp': DateTime.now().toIso8601String(),
        'preferences': prefsData,
      };

      final jsonString = jsonEncode(backupMap);
      final bytes = utf8.encode(jsonString);

      final driveApi = await _getDriveApi();

      final fileList = await driveApi.files.list(
        spaces: 'appDataFolder',
        q: "name = '$_backupFileName' and trashed = false",
        $fields: 'files(id, name)',
      );

      final media = drive.Media(Stream.value(bytes), bytes.length);

      if (fileList.files != null && fileList.files!.isNotEmpty) {
        final fileId = fileList.files!.first.id!;
        final updateFile = drive.File()..name = _backupFileName;
        await driveApi.files.update(updateFile, fileId, uploadMedia: media);
      } else {
        final newFile = drive.File()
          ..name = _backupFileName
          ..parents = ['appDataFolder'];
        await driveApi.files.create(newFile, uploadMedia: media);
      }

      _lastBackupTime = DateTime.now().toString();
    } catch (e) {
      debugPrint('Error in backupData: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Mengunduh prayer_reminder_backup.json dari Google Drive appDataFolder,
  /// menulis ulang seluruh key SharedPreferences, dan menjadwalkan ulang notifikasi sholat.
  Future<void> restoreData() async {
    _isLoading = true;
    notifyListeners();
    try {
      final driveApi = await _getDriveApi();

      final fileList = await driveApi.files.list(
        spaces: 'appDataFolder',
        q: "name = '$_backupFileName' and trashed = false",
        $fields: 'files(id, name)',
      );

      if (fileList.files == null || fileList.files!.isEmpty) {
        throw Exception(
          'File cadangan ($_backupFileName) tidak ditemukan di Google Drive.',
        );
      }

      final fileId = fileList.files!.first.id!;

      final media = await driveApi.files.get(
        fileId,
        downloadOptions: drive.DownloadOptions.fullMedia,
      ) as drive.Media;

      final bytes = await media.stream.fold<List<int>>(
        [],
        (buffer, chunk) => buffer..addAll(chunk),
      );
      final jsonString = utf8.decode(bytes);
      final backupDataMap = jsonDecode(jsonString) as Map<String, dynamic>;

      final rawPrefs = backupDataMap['preferences'] as Map<String, dynamic>?;
      if (rawPrefs == null) {
        throw Exception('Format file cadangan tidak valid.');
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();

      for (final entry in rawPrefs.entries) {
        final key = entry.key;
        final val = entry.value;

        if (val is bool) {
          await prefs.setBool(key, val);
        } else if (val is int) {
          await prefs.setInt(key, val);
        } else if (val is double) {
          await prefs.setDouble(key, val);
        } else if (val is String) {
          await prefs.setString(key, val);
        } else if (val is List) {
          await prefs.setStringList(
            key,
            val.map((e) => e.toString()).toList(),
          );
        }
      }

      // Jadwalkan ulang seluruh notifikasi sholat sesuai lokasi & pengaturan yang dipulihkan
      await NotifService.scheduleAllDailyPrayers();

      _lastBackupTime = DateTime.now().toString();
    } catch (e) {
      debugPrint('Error in restoreData: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}