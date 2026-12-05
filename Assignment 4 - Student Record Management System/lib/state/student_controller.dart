import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../db/local_database.dart';
import '../models/student.dart';
import '../sync/sync_engine.dart';

/// The student list the UI reads from.
///
/// Every write goes to the local database first and is reported as saved
/// immediately — the upload happens afterwards in the background, so the app
/// is fully usable with no connection.
class StudentController extends ChangeNotifier {
  final _local = LocalDatabase.instance;
  final _sync = SyncEngine.instance;
  static const _uuid = Uuid();

  List<Student> students = [];
  String search = '';
  bool loading = true;

  Future<void> load() async {
    students = await _local.students(search: search);
    loading = false;
    notifyListeners();
  }

  Future<void> setSearch(String value) async {
    search = value;
    await load();
  }

  /// True when another active student already has this roll number.
  Future<bool> rollNumberTaken(String rollNumber, {String? exceptId}) =>
      _local.rollNumberTaken(rollNumber.trim(), exceptId: exceptId);

  Future<Student> create({
    required String name,
    required String rollNumber,
    required String registrationNumber,
    String email = '',
    String phone = '',
    String department = '',
    int semester = 1,
    String address = '',
    String notes = '',
  }) async {
    final now = DateTime.now().toUtc();
    final student = Student(
      // Generated here, not by the server, so the record keeps one identity
      // from the moment it is created — offline included.
      id: _uuid.v4(),
      name: name.trim(),
      rollNumber: rollNumber.trim(),
      registrationNumber: registrationNumber.trim(),
      email: email.trim(),
      phone: phone.trim(),
      department: department.trim(),
      semester: semester,
      address: address.trim(),
      notes: notes.trim(),
      updatedAt: now,
      createdAt: now,
      syncStatus: SyncStatus.pending,
    );

    await _local.save(student);
    await load();
    await _sync.onLocalChange();
    return student;
  }

  Future<void> update(Student student) async {
    final updated = student.copyWith(
      updatedAt: DateTime.now().toUtc(),
      syncStatus: SyncStatus.pending,
      clearError: true,
    );
    await _local.save(updated);
    await load();
    await _sync.onLocalChange();
  }

  /// Deletes are soft so the removal can reach the server and other devices.
  /// A hard delete would simply reappear on the next pull.
  Future<void> delete(Student student) async {
    final removed = student.copyWith(
      isDeleted: true,
      updatedAt: DateTime.now().toUtc(),
      syncStatus: SyncStatus.pending,
      clearError: true,
    );
    await _local.save(removed);
    await load();
    await _sync.onLocalChange();
  }

  Future<void> restore(Student student) async {
    final restored = student.copyWith(
      isDeleted: false,
      updatedAt: DateTime.now().toUtc(),
      syncStatus: SyncStatus.pending,
      clearError: true,
    );
    await _local.save(restored);
    await load();
    await _sync.onLocalChange();
  }
}
