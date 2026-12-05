import 'package:flutter/material.dart';

import '../models/student.dart';
import '../sync/sync_engine.dart';

/// Colour and icon for each per-record sync status.
({Color color, IconData icon}) styleFor(SyncStatus status) =>
    switch (status) {
      SyncStatus.pending => (
          color: const Color(0xFFF59E0B),
          icon: Icons.schedule_rounded
        ),
      SyncStatus.syncing => (
          color: const Color(0xFF3B82F6),
          icon: Icons.sync_rounded
        ),
      SyncStatus.synced => (
          color: const Color(0xFF10B981),
          icon: Icons.cloud_done_rounded
        ),
      SyncStatus.failed => (
          color: const Color(0xFFEF4444),
          icon: Icons.error_outline_rounded
        ),
    };

/// Small badge shown on a student row.
class SyncBadge extends StatelessWidget {
  final SyncStatus status;
  final bool compact;

  const SyncBadge({super.key, required this.status, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final style = styleFor(status);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: style.color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: style.color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(style.icon, size: compact ? 12 : 14, color: style.color),
          SizedBox(width: compact ? 4 : 6),
          Text(
            status.label,
            style: TextStyle(
              color: style.color,
              fontSize: compact ? 10 : 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// App-bar indicator for the engine as a whole.
class SyncStatusBar extends StatelessWidget {
  final SyncEngine engine;
  final VoidCallback onTap;

  const SyncStatusBar({
    super.key,
    required this.engine,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final (label, color, icon) = switch (engine.state) {
      SyncState.syncing => ('Syncing…', const Color(0xFF3B82F6), Icons.sync_rounded),
      SyncState.synced => ('Synced', const Color(0xFF10B981), Icons.cloud_done_rounded),
      SyncState.offline => ('Offline', const Color(0xFF6B7280), Icons.cloud_off_rounded),
      SyncState.failed => ('Sync failed', const Color(0xFFEF4444), Icons.error_outline_rounded),
      SyncState.idle => ('Idle', const Color(0xFF6B7280), Icons.cloud_queue_rounded),
    };

    final pending = engine.pendingCount;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (engine.state == SyncState.syncing)
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Color(0xFF3B82F6),
                ),
              )
            else
              Icon(icon, size: 16, color: color),
            const SizedBox(width: 7),
            Text(
              pending > 0 && engine.state != SyncState.syncing
                  ? '$label · $pending pending'
                  : label,
              style: TextStyle(
                color: color,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
