// Tests for the local database and the offline-sync guarantees.

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:student_records/db/local_database.dart';
import 'package:student_records/models/student.dart';

Student makeStudent({
  required String id,
  String name = 'Test Student',
  String roll = 'R-001',
  bool deleted = false,
  DateTime? updatedAt,
  SyncStatus status = SyncStatus.pending,
}) {
  final now = updatedAt ?? DateTime.now().toUtc();
  return Student(
    id: id,
    name: name,
    rollNumber: roll,
    registrationNumber: 'REG-$roll',
    department: 'Computer Science',
    semester: 5,
    isDeleted: deleted,
    updatedAt: now,
    createdAt: now,
    syncStatus: status,
  );
}

void main() {
  final db = LocalDatabase.instance;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() => db.clear());

  group('local storage', () {
    test('a student can be saved, found and searched', () async {
      await db.save(makeStudent(id: 'a', name: 'Ayesha Khan', roll: 'BCS-101'));

      expect((await db.findById('a'))!.name, 'Ayesha Khan');
      expect((await db.students(search: 'Ayesha')).length, 1);
      expect((await db.students(search: 'BCS-101')).length, 1);
      expect((await db.students(search: 'Computer')).length, 1);
      expect((await db.students(search: 'nobody')), isEmpty);
    });

    test('deleted students disappear from the list but stay on disk',
        () async {
      await db.save(makeStudent(id: 'a', roll: 'BCS-101'));
      expect((await db.students()).length, 1);

      await db.save(makeStudent(id: 'a', roll: 'BCS-101', deleted: true));

      // Hidden from the UI...
      expect(await db.students(), isEmpty);
      // ...but kept so the deletion can be pushed to the server.
      expect((await db.findById('a'))!.isDeleted, isTrue);
      expect((await db.unsynced()).length, 1);
    });

    test('an active roll number cannot be reused', () async {
      await db.save(makeStudent(id: 'a', roll: 'BCS-101'));

      expect(await db.rollNumberTaken('BCS-101'), isTrue);
      expect(await db.rollNumberTaken('BCS-101', exceptId: 'a'), isFalse);
      expect(await db.rollNumberTaken('BCS-999'), isFalse);
    });

    test('a deleted record frees its roll number again', () async {
      await db.save(makeStudent(id: 'a', roll: 'BCS-101', deleted: true));
      expect(await db.rollNumberTaken('BCS-101'), isFalse);

      // And the same roll number can be given to a new student.
      await db.save(makeStudent(id: 'b', roll: 'BCS-101'));
      expect((await db.students()).length, 1);
    });
  });

  group('sync bookkeeping', () {
    test('only unsynced records are queued for upload', () async {
      await db.save(makeStudent(id: 'a', roll: 'R1', status: SyncStatus.synced));
      await db.save(makeStudent(id: 'b', roll: 'R2', status: SyncStatus.pending));
      await db.save(makeStudent(id: 'c', roll: 'R3', status: SyncStatus.failed));

      final queue = await db.unsynced();
      expect(queue.map((s) => s.id).toSet(), {'b', 'c'});
    });

    test('status counts cover every state', () async {
      await db.save(makeStudent(id: 'a', roll: 'R1', status: SyncStatus.synced));
      await db.save(makeStudent(id: 'b', roll: 'R2', status: SyncStatus.pending));
      await db.save(makeStudent(id: 'c', roll: 'R3', status: SyncStatus.pending));

      final counts = await db.statusCounts();
      expect(counts[SyncStatus.synced], 1);
      expect(counts[SyncStatus.pending], 2);
    });

    test('a failed upload keeps the record queued with its error', () async {
      await db.save(makeStudent(id: 'a', roll: 'R1'));
      await db.setSyncStatus('a', SyncStatus.failed, error: 'network down');

      final student = (await db.findById('a'))!;
      expect(student.syncStatus, SyncStatus.failed);
      expect(student.lastError, 'network down');
      expect((await db.unsynced()).length, 1);
    });

    test('the pull watermark round-trips', () async {
      expect(await db.lastPulledAt(), isNull);

      final stamp = DateTime.utc(2026, 12, 5, 10, 30);
      await db.setLastPulledAt(stamp);
      expect(await db.lastPulledAt(), stamp);
    });
  });

  group('re-syncing is safe', () {
    test('saving the same id twice updates rather than duplicating', () async {
      await db.save(makeStudent(id: 'a', name: 'First', roll: 'R1'));
      await db.save(makeStudent(id: 'a', name: 'Second', roll: 'R1'));

      final all = await db.students();
      expect(all.length, 1);
      expect(all.single.name, 'Second');
    });

    test('a batch from the server applies as one unit', () async {
      await db.saveAll([
        makeStudent(id: 'a', roll: 'R1', status: SyncStatus.synced),
        makeStudent(id: 'b', roll: 'R2', status: SyncStatus.synced),
        makeStudent(id: 'c', roll: 'R3', status: SyncStatus.synced),
      ]);

      expect((await db.students()).length, 3);
      expect(await db.unsynced(), isEmpty);
    });
  });

  group('model mapping', () {
    test('a record survives a round trip through the local tables', () async {
      final original = makeStudent(id: 'a', name: 'Bilal', roll: 'BCS-7');
      await db.save(original);

      final loaded = (await db.findById('a'))!;
      expect(loaded.name, original.name);
      expect(loaded.rollNumber, original.rollNumber);
      expect(loaded.registrationNumber, original.registrationNumber);
      expect(loaded.department, original.department);
      expect(loaded.semester, original.semester);
      expect(loaded.syncStatus, original.syncStatus);
      expect(loaded.updatedAt, original.updatedAt);
    });

    test('a Supabase row is read back as already synced', () {
      final student = Student.fromRemoteMap({
        'id': 'a',
        'name': 'Hamza',
        'roll_number': 'BCS-9',
        'registration_number': 'REG-9',
        'semester': 3,
        'is_deleted': false,
        'updated_at': '2026-12-05T10:00:00.000Z',
        'created_at': '2026-12-01T10:00:00.000Z',
      });

      expect(student.syncStatus, SyncStatus.synced);
      expect(student.semester, 3);
      expect(student.updatedAt.isUtc, isTrue);
    });

    test('the payload sent to Supabase carries no local sync columns', () {
      final map = makeStudent(id: 'a').toRemoteMap();
      expect(map.containsKey('sync_status'), isFalse);
      expect(map.containsKey('last_error'), isFalse);
      expect(map['id'], 'a');
      expect(map['is_deleted'], false);
    });
  });
}
