import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

/// Watches the network and reports when a connection comes back.
///
/// Being attached to a network is not the same as the server answering, so
/// the sync engine confirms with a ping before trusting this.
class ConnectivityService {
  ConnectivityService._();
  static final ConnectivityService instance = ConnectivityService._();

  final _connectivity = Connectivity();
  final _onlineController = StreamController<bool>.broadcast();

  bool _online = true;
  bool get isOnline => _online;

  /// Emits whenever the device goes online or offline.
  Stream<bool> get onStatusChange => _onlineController.stream;

  StreamSubscription<List<ConnectivityResult>>? _subscription;

  /// True when the platform cannot report connectivity at all. The sync
  /// engine then relies purely on whether requests succeed.
  bool reportingUnavailable = false;

  Future<void> start() async {
    // Platform connectivity reporting is a convenience, not a requirement:
    // some Linux desktops have no D-Bus/NetworkManager and this throws. The
    // engine's own ping is the real test, so a failure here must not stop
    // syncing from working.
    try {
      _online = _hasNetwork(await _connectivity.checkConnectivity());
    } catch (error) {
      debugPrint('Connectivity reporting unavailable: $error');
      reportingUnavailable = true;
      _online = true;
      return;
    }

    // The plugin can report its failure asynchronously, after `listen` has
    // already returned — on Linux without D-Bus it does exactly that. A
    // guarded zone is the only way to keep that out of the app's error
    // handler; the engine falls back to deciding by request.
    runZonedGuarded(
      () {
        _subscription = _connectivity.onConnectivityChanged.listen(
          (results) {
            final online = _hasNetwork(results);
            if (online == _online) return;
            _online = online;
            debugPrint('Connectivity changed: ${online ? 'online' : 'offline'}');
            _onlineController.add(online);
          },
          onError: (Object error) {
            debugPrint('Connectivity stream error: $error');
            reportingUnavailable = true;
          },
        );
      },
      (error, stack) {
        debugPrint('Connectivity stream unavailable: $error');
        reportingUnavailable = true;
      },
    );
  }

  static bool _hasNetwork(List<ConnectivityResult> results) =>
      results.any((r) => r != ConnectivityResult.none);

  /// Lets the sync engine correct the cached value when a request proves the
  /// network is actually unusable (or usable again).
  void overrideStatus(bool online) {
    if (_online == online) return;
    _online = online;
    _onlineController.add(online);
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
    await _onlineController.close();
  }
}
