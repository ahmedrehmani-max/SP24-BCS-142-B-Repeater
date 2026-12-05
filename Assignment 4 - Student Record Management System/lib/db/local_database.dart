import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/student.dart';

/// The device's own copy of the data.
///
/// This is the source of truth the UI reads from, so the app works with no
/// internet at all. The cloud is a mirror that the sync engine keeps up to
/// date in the background.
class LocalDatabase {
  LocalDatabase._();
  static final LocalDatabase instance = LocalDatabase._();

  static Database? _database;

  Future<Database> get database async => _database ??= await _open();

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'student_records.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE students (
            id                  TEXT PRIMARY KEY,
            name                TEXT NOT NULL,
            roll_number         TEXT NOT NULL,
            registration_number TEXT NOT NULL,
            email               TEXT NOT NULL DEFAULT '',
            phone               TEXT NOT NULL DEFAULT '',
            department          TEXT NOT NULL DEFAULT '',
            semester            INTEGER NOT NULL DEFAULT 1,
            address             TEXT NOT NULL DEFAULT '',
            notes               TEXT NOT NULL DEFAULT '',
            is_deleted          INTEGER NOT NULL DEFAULT 0,
            updated_at          TEXT NOT NULL,
            created_at          TEXT NOT NULL,
            sync_status         TEXT NOT NULL DEFAULT 'pending',
            last_error          TEXT
          )
        ''');
        await db.execute(
          'CREATE INDEX students_sync_status_idx ON students (sync_status)',
        );
        // A roll number identifies a student, so it must not repeat among the
        // records that are still active.
        await db.execute(
          'CREATE UNIQUE INDEX students_roll_unique_idx '
          'ON students (roll_number) WHERE is_deleted = 0',
        );
        await db.execute('''
          CREATE TABLE sync_meta (
            key   TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');
      },
    );
  }

  // --------------------------------------------------------------- reading

  /// Active records, newest first. [search] matches name, roll number,
  /// registration number or department.
  Future<List<Student>> students({String search = ''}) async {
    final db = await database;
    final query = search.trim();
    final rows = await db.query(
      'students',
      where: query.isEmpty
          ? 'is_deleted = 0'
          : 'is_deleted = 0 AND (name LIKE ? OR roll_number LIKE ? '
              'OR registration_number LIKE ? OR department LIKE ?)',
      whereArgs: query.isEmpty
          ? null
          : ['%$query%', '%$query%', '%$query%', '%$query%'],
      orderBy: 'updated_at DESC',
    );
    return rows.map(Student.fromLocalMap).toList();
  }

  Future<Student?> findById(String id) async {
    final db = await database;
    final rows = await db.query('students', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Student.fromLocalMap(rows.first);
  }

  /// True when another active record already uses [rollNumber].
  Future<bool> rollNumberTaken(String rollNumber, {String? exceptId}) async {
    final db = await database;
    final rows = await db.query(
      'students',
      where: 'roll_number = ? AND is_deleted = 0'
          '${exceptId == null ? '' : ' AND id != ?'}',
      whereArgs: [rollNumber, ?exceptId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  /// Everything still waiting to reach the server, oldest change first.
  Future<List<Student>> unsynced() async {
    final db = await database;
    final rows = await db.query(
      'students',
      where: "sync_status != 'synced'",
      orderBy: 'updated_at ASC',
    );
    return rows.map(Student.fromLocalMap).toList();
  }

  Future<Map<SyncStatus, int>> statusCounts() async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT sync_status, COUNT(*) AS c FROM students GROUP BY sync_status',
    );
    return {
      for (final row in rows)
        SyncStatus.parse(row['sync_status'] as String?):
            (row['c'] as int?) ?? 0,
    };
  }

  // --------------------------------------------------------------- writing

  /// Inserts or replaces a record. Used for local edits and for rows pulled
  /// down from the server.
  Future<void> save(Student student) async {
    final db = await database;
    await db.insert(
      'students',
      student.toLocalMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Applies a batch of server rows in one transaction, so an interrupted
  /// sync can never leave the local database half-updated.
  Future<void> saveAll(List<Student> students) async {
    if (students.isEmpty) return;
    final db = await database;
    await db.transaction((txn) async {
      for (final student in students) {
        await txn.insert(
          'students',
          student.toLocalMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<void> setSyncStatus(
    String id,
    SyncStatus status, {
    String? error,
  }) async {
    final db = await database;
    await db.update(
      'students',
      {'sync_status': status.name, 'last_error': error},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> setSyncStatusForAll(
    List<String> ids,
    SyncStatus status, {
    String? error,
  }) async {
    if (ids.isEmpty) return;
    final db = await database;
    await db.transaction((txn) async {
      for (final id in ids) {
        await txn.update(
          'students',
          {'sync_status': status.name, 'last_error': error},
          where: 'id = ?',
          whereArgs: [id],
        );
      }
    });
  }

  // ------------------------------------------------------------ sync state

  Future<DateTime?> lastPulledAt() async {
    final db = await database;
    final rows = await db.query(
      'sync_meta',
      where: 'key = ?',
      whereArgs: ['last_pulled_at'],
    );
    if (rows.isEmpty) return null;
    return DateTime.tryParse(rows.first['value'] as String)?.toUtc();
  }

  Future<void> setLastPulledAt(DateTime value) async {
    final db = await database;
    await db.insert(
      'sync_meta',
      {'key': 'last_pulled_at', 'value': value.toUtc().toIso8601String()},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Used by the tests and by "clear local data".
  Future<void> clear() async {
    final db = await database;
    await db.delete('students');
    await db.delete('sync_meta');
  }
}
