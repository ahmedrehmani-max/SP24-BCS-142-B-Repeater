import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';
import '../models/student.dart';

/// Thin wrapper over the Supabase `students` table.
class RemoteApi {
  RemoteApi._();
  static final RemoteApi instance = RemoteApi._();

  SupabaseClient get _client => Supabase.instance.client;

  static Future<void> init() async {
    await Supabase.initialize(
      url: Config.supabaseUrl,
      publishableKey: Config.supabaseAnonKey,
    );
  }

  /// Sends records to the server.
  ///
  /// Upserting on the primary key is what makes a retry safe: a record that
  /// was actually written before a timeout is updated, not duplicated.
  Future<void> upsertAll(List<Student> students) async {
    if (students.isEmpty) return;
    await _client
        .from(Config.studentsTable)
        .upsert(students.map((s) => s.toRemoteMap()).toList());
  }

  /// Rows changed on the server since [since] (everything, first time).
  Future<List<Student>> changesSince(DateTime? since) async {
    final query = _client.from(Config.studentsTable).select();
    final rows = since == null
        ? await query.order('updated_at')
        : await query
            .gt('updated_at', since.toUtc().toIso8601String())
            .order('updated_at');

    return (rows as List)
        .cast<Map<String, dynamic>>()
        .map(Student.fromRemoteMap)
        .toList();
  }

  /// A cheap call used to decide whether the server is actually reachable —
  /// being on a network does not guarantee the backend answers.
  Future<bool> ping() async {
    try {
      await _client.from(Config.studentsTable).select('id').limit(1);
      return true;
    } catch (_) {
      return false;
    }
  }
}
