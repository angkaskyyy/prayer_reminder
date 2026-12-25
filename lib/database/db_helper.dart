import 'package:intl/intl.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/medication.dart';

class DbHelper {
  DbHelper._();
  static final DbHelper instance = DbHelper._();
  static Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'medical_reminder.db');
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE medications (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            form TEXT NOT NULL,
            dose REAL NOT NULL,
            unit TEXT NOT NULL,
            stock INTEGER NOT NULL,
            instruction TEXT NOT NULL,
            time_str TEXT NOT NULL,
            start_date TEXT NOT NULL,
            total_doses INTEGER NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE schedules (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            medication_id INTEGER NOT NULL,
            date_str TEXT NOT NULL,
            time_str TEXT NOT NULL,
            status TEXT NOT NULL DEFAULT 'PENDING',
            taken_at TEXT,
            FOREIGN KEY (medication_id) REFERENCES medications (id) ON DELETE CASCADE
          )
        ''');
      },
    );
    return _db!;
  }

  /// Simpan obat baru dan buat jadwal sesuai jumlah dosis (bukan tanpa batas)
  Future<int> insertMedicationWithSchedules(Medication med) async {
    final db = await database;
    final medId = await db.insert('medications', med.toMap());
    await _generateSchedulesForMedication(db, medId, med);
    return medId;
  }

  Future<void> _generateSchedulesForMedication(
    Database db,
    int medId,
    Medication med,
  ) async {
    final start = DateFormat('yyyy-MM-dd').parse(med.startDate);
    final count = med.totalDoses > 0 ? med.totalDoses : 1;
    final batch = db.batch();
    for (int i = 0; i < count; i++) {
      final date = start.add(Duration(days: i));
      batch.insert('schedules', {
        'medication_id': medId,
        'date_str': DateFormat('yyyy-MM-dd').format(date),
        'time_str': med.timeStr,
        'status': 'PENDING',
        'taken_at': null,
      });
    }
    await batch.commit(noResult: true);
  }

  /// Ambil jadwal untuk tanggal tertentu
  Future<List<DoseSchedule>> getSchedulesByDate(DateTime date) async {
    final db = await database;
    final dateStr = DateFormat('yyyy-MM-dd').format(date);
    final rows = await db.rawQuery('''
      SELECT 
        s.id AS schedule_id,
        s.medication_id,
        s.date_str,
        s.time_str AS schedule_time,
        s.status,
        s.taken_at,
        m.name,
        m.form,
        m.dose,
        m.unit,
        m.stock,
        m.instruction,
        m.time_str AS med_time,
        m.start_date,
        m.total_doses
      FROM schedules s
      INNER JOIN medications m ON s.medication_id = m.id
      WHERE s.date_str = ?
      ORDER BY s.time_str ASC
    ''', [dateStr]);
    return rows.map((r) => DoseSchedule.fromJoinedMap(r)).toList();
  }

  /// Ambil SEMUA obat untuk tab Daftar & Riwayat Obat (termasuk stok 0)
  Future<List<Medication>> getAllMedications() async {
    final db = await database;
    final rows = await db.query('medications', orderBy: 'id DESC');
    return rows.map((r) => Medication.fromMap(r)).toList();
  }

  /// Tandai TAKEN dengan jam minum aktual & kurangi stok
  Future<void> markAsTaken({
    required int scheduleId,
    required int medicationId,
    required String takenAt,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      final current = await txn.query(
        'schedules',
        columns: ['status'],
        where: 'id = ?',
        whereArgs: [scheduleId],
      );
      final wasTaken =
          current.isNotEmpty && current.first['status'] == 'TAKEN';

      // Baca dose
      final medRows = await txn.query('medications',
          columns: ['dose'], where: 'id = ?', whereArgs: [medicationId]);
      final doseVal = (medRows.first['dose'] as num?)?.toDouble() ?? 1.0;
      final doseQty = doseVal.ceil() > 0 ? doseVal.ceil() : 1;

      await txn.update(
        'schedules',
        {'status': 'TAKEN', 'taken_at': takenAt},
        where: 'id = ?',
        whereArgs: [scheduleId],
      );

      if (!wasTaken) {
        await txn.rawUpdate(
          'UPDATE medications SET stock = MAX(0, stock - ?) WHERE id = ?',
          [doseQty, medicationId],
        );
      }
    });
  }

  /// Undo TAKEN, kembalikan stok
  Future<void> unmarkTaken({
    required int scheduleId,
    required int medicationId,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      final current = await txn.query(
        'schedules',
        columns: ['status'],
        where: 'id = ?',
        whereArgs: [scheduleId],
      );
      final wasTaken =
          current.isNotEmpty && current.first['status'] == 'TAKEN';

      if (wasTaken) {
        final medRows = await txn.query('medications',
            columns: ['dose'], where: 'id = ?', whereArgs: [medicationId]);
        final doseVal = (medRows.first['dose'] as num?)?.toDouble() ?? 1.0;
        final doseQty = doseVal.ceil() > 0 ? doseVal.ceil() : 1;

        await txn.update(
          'schedules',
          {'status': 'PENDING', 'taken_at': null},
          where: 'id = ?',
          whereArgs: [scheduleId],
        );

        await txn.rawUpdate(
          'UPDATE medications SET stock = stock + ? WHERE id = ?',
          [doseQty, medicationId],
        );
      }
    });
  }

  /// Tandai SKIPPED, kembalikan stok jika sebelumnya TAKEN
  Future<void> markAsSkipped({
    required int scheduleId,
    required int medicationId,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      final current = await txn.query(
        'schedules',
        columns: ['status'],
        where: 'id = ?',
        whereArgs: [scheduleId],
      );
      final wasTaken =
          current.isNotEmpty && current.first['status'] == 'TAKEN';

      if (wasTaken) {
        final medRows = await txn.query('medications',
            columns: ['dose'], where: 'id = ?', whereArgs: [medicationId]);
        final doseVal = (medRows.first['dose'] as num?)?.toDouble() ?? 1.0;
        final doseQty = doseVal.ceil() > 0 ? doseVal.ceil() : 1;

        await txn.rawUpdate(
          'UPDATE medications SET stock = stock + ? WHERE id = ?',
          [doseQty, medicationId],
        );
      }

      await txn.update(
        'schedules',
        {'status': 'SKIPPED', 'taken_at': null},
        where: 'id = ?',
        whereArgs: [scheduleId],
      );
    });
  }

  /// Edit obat & perbarui jadwal yang masih PENDING
  Future<void> updateMedication(Medication med) async {
    if (med.id == null) return;
    final db = await database;
    await db.update(
      'medications',
      med.toMap(),
      where: 'id = ?',
      whereArgs: [med.id],
    );
    await db.update(
      'schedules',
      {'time_str': med.timeStr},
      where: 'medication_id = ? AND status = ?',
      whereArgs: [med.id, 'PENDING'],
    );
  }

  /// Isi ulang stok obat
  Future<void> refillStock(int medicationId, int addedStock) async {
    final db = await database;
    await db.rawUpdate(
      'UPDATE medications SET stock = stock + ? WHERE id = ?',
      [addedStock, medicationId],
    );
  }

  /// Opsi Hapus 1: Hanya dosis tanggal ini
  Future<void> deleteSingleSchedule(int scheduleId) async {
    final db = await database;
    await db.delete('schedules', where: 'id = ?', whereArgs: [scheduleId]);
  }

  /// Opsi Hapus 2: Semua dosis ke depan mulai tanggal dipilih
  Future<void> deleteFutureSchedules(int medicationId, String fromDate) async {
    final db = await database;
    await db.delete(
      'schedules',
      where: 'medication_id = ? AND date_str >= ?',
      whereArgs: [medicationId, fromDate],
    );
  }

  /// Opsi Hapus 3: Hapus permanen obat & seluruh riwayatnya
  Future<void> deleteMedicationPermanently(int medicationId) async {
    final db = await database;
    await db.delete(
      'schedules',
      where: 'medication_id = ?',
      whereArgs: [medicationId],
    );
    await db.delete(
      'medications',
      where: 'id = ?',
      whereArgs: [medicationId],
    );
  }

  /// Hitung persentase kepatuhan (TAKEN vs total TAKEN + SKIPPED)
  Future<double> getAdherenceRate() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT 
        SUM(CASE WHEN status = 'TAKEN' THEN 1 ELSE 0 END) AS taken_count,
        SUM(CASE WHEN status IN ('TAKEN', 'SKIPPED') THEN 1 ELSE 0 END) AS decided_count
      FROM schedules
    ''');
    final taken = (rows.first['taken_count'] as num?)?.toInt() ?? 0;
    final decided = (rows.first['decided_count'] as num?)?.toInt() ?? 0;
    if (decided == 0) return 100.0;
    return (taken / decided) * 100.0;
  }
}
