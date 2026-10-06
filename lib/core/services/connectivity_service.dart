import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

/// Reachability of a network, as far as the OS is concerned.
///
/// Deliberately not a captive-portal check: the app is offline-first, so this
/// only gates the handful of features that genuinely cannot run on-device
/// (cloud sync, AI tools, server-side conversion).
class ConnectivityService {
  ConnectivityService([Connectivity? connectivity])
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  Future<bool> get isOnline async =>
      _isOnline(await _connectivity.checkConnectivity());

  /// Emits `true` when at least one transport is available.
  ///
  /// Distinct consecutive values only, so a Wi-Fi→cellular handover does not
  /// rebuild every listening widget.
  Stream<bool> get onStatusChanged =>
      _connectivity.onConnectivityChanged.map(_isOnline).distinct();

  bool _isOnline(List<ConnectivityResult> results) => results.any(
    (ConnectivityResult r) =>
        r != ConnectivityResult.none && r != ConnectivityResult.bluetooth,
  );

  /// True when the active connection is metered, so large uploads can warn
  /// before burning a user's data allowance.
  Future<bool> get isMetered async {
    final List<ConnectivityResult> results = await _connectivity
        .checkConnectivity();
    return results.contains(ConnectivityResult.mobile) &&
        !results.contains(ConnectivityResult.wifi) &&
        !results.contains(ConnectivityResult.ethernet);
  }
}
