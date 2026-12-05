import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../db/local_database.dart';
import '../models/student.dart';
import '../state/student_controller.dart';
import '../sync/sync_engine.dart';
import '../widgets/sync_widgets.dart';

/// Synchronisation status: the overall state, a per-status breakdown and the
/// records still waiting to reach the server.
class SyncScreen extends StatefulWidget {
  const SyncScreen({super.key});

  @override
  State<SyncScreen> createState() => _SyncScreenState();
}

class _SyncScreenState extends State<SyncScreen> {
  Map<SyncStatus, int> counts = {};
  List<Student> queue = [];

  @override
  void initState() {
    super.initState();
    _load();
    // A background sync can finish while this screen is open, so the counts
    // and the queue have to follow the engine rather than only refreshing
    // when the user pulls down.
    SyncEngine.instance.addListener(_onEngineChanged);
  }

  @override
  void dispose() {
    SyncEngine.instance.removeListener(_onEngineChanged);
    super.dispose();
  }

  void _onEngineChanged() => _load();

  Future<void> _load() async {
    final c = await LocalDatabase.instance.statusCounts();
    final q = await LocalDatabase.instance.unsynced();
    if (!mounted) return;
    setState(() {
      counts = c;
      queue = q;
    });
  }

  @override
  Widget build(BuildContext context) {
    final engine = context.watch<SyncEngine>();
    final format = DateFormat('d MMM yyyy, HH:mm:ss');

    return Scaffold(
      appBar: AppBar(title: const Text('Synchronisation')),
      body: RefreshIndicator(
        onRefresh: () async {
          final students = context.read<StudentController>();
          await engine.syncNow(reason: 'sync screen');
          await _load();
          await students.load();
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 30),
          children: [
            _overallCard(engine, format),
            const SizedBox(height: 16),
            const Text(
              'Records by status',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final status in SyncStatus.values)
                  Expanded(child: _countTile(status, counts[status] ?? 0)),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              queue.isEmpty
                  ? 'Upload queue'
                  : 'Upload queue (${queue.length})',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            if (queue.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Text(
                  'Nothing waiting — every record is on the server.',
                  style: TextStyle(color: Colors.grey),
                ),
              )
            else
              for (final student in queue)
                Card(
                  child: ListTile(
                    leading: Icon(styleFor(student.syncStatus).icon,
                        color: styleFor(student.syncStatus).color),
                    title: Text(student.name),
                    subtitle: Text(
                      '${student.rollNumber}'
                      '${student.isDeleted ? '  •  deletion pending' : ''}'
                      '${student.lastError == null ? '' : '\n${student.lastError}'}',
                    ),
                    isThreeLine: student.lastError != null,
                    trailing: SyncBadge(status: student.syncStatus, compact: true),
                  ),
                ),
            const SizedBox(height: 20),
            _howItWorks(),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: engine.state == SyncState.syncing
            ? null
            : () async {
                final students = context.read<StudentController>();
                await engine.syncNow();
                await _load();
                await students.load();
              },
        icon: const Icon(Icons.sync_rounded),
        label: const Text('Sync now'),
      ),
    );
  }

  Widget _overallCard(SyncEngine engine, DateFormat format) {
    final (label, color, icon) = switch (engine.state) {
      SyncState.syncing => ('Syncing', const Color(0xFF3B82F6), Icons.sync_rounded),
      SyncState.synced => ('All synced', const Color(0xFF10B981), Icons.cloud_done_rounded),
      SyncState.offline => ('Offline', const Color(0xFF6B7280), Icons.cloud_off_rounded),
      SyncState.failed => ('Sync failed', const Color(0xFFEF4444), Icons.error_outline_rounded),
      SyncState.idle => ('Idle', const Color(0xFF6B7280), Icons.cloud_queue_rounded),
    };

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 30),
              const SizedBox(width: 12),
              Text(
                label,
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            engine.lastSyncedAt == null
                ? 'Not synced yet in this session.'
                : 'Last successful sync: '
                    '${format.format(engine.lastSyncedAt!)}',
            style: const TextStyle(fontSize: 13),
          ),
          const SizedBox(height: 4),
          Text(
            'Automatic sync runs every '
            '${Config.syncInterval.inSeconds}s while online, and immediately '
            'when the connection returns.',
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
          if (engine.lastError != null) ...[
            const SizedBox(height: 10),
            Text(
              engine.lastError!,
              style: const TextStyle(fontSize: 12, color: Color(0xFFEF4444)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _countTile(SyncStatus status, int count) {
    final style = styleFor(status);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 3),
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: style.color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Icon(style.icon, color: style.color, size: 19),
          const SizedBox(height: 5),
          Text(
            '$count',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: style.color,
            ),
          ),
          Text(
            status.label,
            style: TextStyle(fontSize: 10.5, color: style.color),
          ),
        ],
      ),
    );
  }

  Widget _howItWorks() => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.grey.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'How syncing works',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 8),
            Text(
              '• Every change is written to this device first, so the app '
              'works with no internet.\n'
              '• Each record carries an ID created on the device, so sending '
              'it again updates the same row instead of making a copy.\n'
              '• Deletions are kept as marked-deleted rows so they reach the '
              'server too.\n'
              '• When both sides changed a record, the newer edit wins; a '
              'local change that has not uploaded yet is never overwritten.\n'
              '• A failed upload keeps the record queued and retries on the '
              'next sync.',
              style: TextStyle(fontSize: 12, height: 1.5),
            ),
          ],
        ),
      );
}
