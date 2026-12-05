import 'dart:async';

import 'package:flutter/foundation.dart';

import '../config.dart';
import '../db/local_database.dart';
import '../models/student.dart';
import '../services/connectivity_service.dart';
import '../services/remote_api.dart';

/// Overall state of the sync engine, shown in the app bar.
enum SyncState { idle, syncing, synced, offline, failed }

/// Keeps the local database and Supabase in step.
///
/// Runs automatically: at startup, whenever the connection returns, after
/// every local edit, and on a timer while online. Each run pushes local
/// changes first, then pulls anything new from the server.
class SyncEngine extends ChangeNotifier {
  SyncEngine._();
  static final SyncEngine instance = SyncEngine._();

  final _local = LocalDatabase.instance;
  final _remote = RemoteApi.instance;
  final _connectivity = ConnectivityService.instance;

  SyncState state = SyncState.idle;
  String? lastError;
  DateTime? lastSyncedAt;
  int pendingCount = 0;

  Timer? _timer;
  StreamSubscription<bool>? _connectivitySubscription;

  /// Guards against two syncs running at once — a second pass while the first
  /// is mid-flight could upload the same record twice.
  bool _running = false;

  /// Set when a change lands during a run, so the engine syncs again instead
  /// of leaving that change sitting until the next tick.
  bool _resyncRequested = false;

  Future<void> start() async {
    try {
      await _connectivity.start();
    } catch (error) {
      debugPrint('Connectivity watcher failed to start: $error');
    }

    _connectivitySubscription = _connectivity.onStatusChange.listen((online) {
      if (online) {
        debugPrint('Connection restored — syncing');
        unawaited(syncNow(reason: 'connection restored'));
      } else {
        state = SyncState.offline;
        notifyListeners();
      }
    });

    _timer = Timer.periodic(Config.syncInterval, (_) {
      // When the platform cannot report connectivity, try anyway: the ping
      // inside syncNow() decides whether the server is actually reachable.
      if (_connectivity.isOnline || _connectivity.reportingUnavailable) {
        unawaited(syncNow(reason: 'scheduled'));
      }
    });

    await refreshPendingCount();
    unawaited(syncNow(reason: 'startup'));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _connectivitySubscription?.cancel();
    super.dispose();
  }

  Future<void> refreshPendingCount() async {
    final counts = await _local.statusCounts();
    pendingCount = (counts[SyncStatus.pending] ?? 0) +
        (counts[SyncStatus.failed] ?? 0) +
        (counts[SyncStatus.syncing] ?? 0);
    notifyListeners();
  }

  /// Called after every local create / update / delete.
  Future<void> onLocalChange() async {
    await refreshPendingCount();
    if (_connectivity.isOnline || _connectivity.reportingUnavailable) {
      unawaited(syncNow(reason: 'local change'));
    }
  }

  /// Runs one full sync. Safe to call at any time.
  Future<void> syncNow({String reason = 'manual'}) async {
    if (_running) {
      _resyncRequested = true;
      return;
    }
    _running = true;

    try {
      state = SyncState.syncing;
      lastError = null;
      notifyListeners();

      // A reachable server is the real test, not the network flag.
      if (!await _remote.ping()) {
        _connectivity.overrideStatus(false);
        state = SyncState.offline;
        await refreshPendingCount();
        notifyListeners();
        return;
      }
      _connectivity.overrideStatus(true);

      debugPrint('Sync started ($reason)');
      await _push();
      await _pull();

      lastSyncedAt = DateTime.now();
      state = SyncState.synced;
      await refreshPendingCount();
    } catch (error, stack) {
      debugPrint('Sync failed: $error\n$stack');
      lastError = error.toString();
      state = SyncState.failed;
      await refreshPendingCount();
    } finally {
      _running = false;
      notifyListeners();

      if (_resyncRequested) {
        _resyncRequested = false;
        unawaited(syncNow(reason: 'queued change'));
      }
    }
  }

  /// Uploads everything that is not marked synced.
  ///
  /// Records are sent in one upsert keyed on the id, so a half-finished run
  /// or a retry can never create duplicates. If the upload throws, the
  /// records go back to `failed` and are picked up by the next run.
  Future<void> _push() async {
    final outbox = await _local.unsynced();
    if (outbox.isEmpty) return;

    final ids = outbox.map((s) => s.id).toList();
    await _local.setSyncStatusForAll(ids, SyncStatus.syncing);
    notifyListeners();

    try {
      await _remote.upsertAll(outbox);
      await _local.setSyncStatusForAll(ids, SyncStatus.synced);
      debugPrint('Pushed ${outbox.length} record(s)');
    } catch (error) {
      await _local.setSyncStatusForAll(
        ids,
        SyncStatus.failed,
        error: error.toString(),
      );
      rethrow;
    }
  }

  /// Brings down rows changed on the server.
  ///
  /// A record the device has not finished uploading is left alone: its newer
  /// local edit would otherwise be overwritten by the older server copy.
  /// Otherwise the newer `updated_at` wins.
  Future<void> _pull() async {
    final since = await _local.lastPulledAt();
    final remote = await _remote.changesSince(since);
    if (remote.isEmpty) return;

    final toApply = <Student>[];
    for (final incoming in remote) {
      final local = await _local.findById(incoming.id);

      if (local != null && local.syncStatus != SyncStatus.synced) continue;
      if (local != null && !incoming.updatedAt.isAfter(local.updatedAt)) {
        continue;
      }
      toApply.add(incoming);
    }

    await _local.saveAll(toApply);

    // Watermark from the server's own timestamps, never the device clock —
    // a device running slow would otherwise skip rows on the next pull.
    final newest = remote
        .map((s) => s.updatedAt)
        .reduce((a, b) => a.isAfter(b) ? a : b);
    await _local.setLastPulledAt(newest);

    debugPrint('Pulled ${remote.length} row(s), applied ${toApply.length}');
  }
}
