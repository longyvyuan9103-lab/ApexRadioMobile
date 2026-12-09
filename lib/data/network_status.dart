import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

/// Whether the device can reach the internet at this moment.
enum NetworkReachability {
  /// Nothing has been checked yet.
  unknown,

  /// A host answered, so the internet is reachable.
  online,

  /// No host answered, so the device is offline right now.
  offline,
}

/// Checks whether one host can be reached.
typedef NetworkHostProbe = Future<bool> Function(String host);

/// Watches whether the device can reach the internet.
///
/// The check opens a plain TCP connection to a well known host. It costs
/// no API quota, a translation service cannot rate limit it and it does
/// not confuse a slow service with a broken network: it only says that
/// the device is offline right now.
///
/// A failed request of the application is reported here as well, so the
/// red sign appears at once instead of after the next check.
class NetworkStatusService extends ChangeNotifier {
  NetworkStatusService({
    List<String>? probeHosts,
    this.probeTimeout = const Duration(seconds: 5),
    this.checkInterval = const Duration(seconds: 20),
    this.probe,
  }) : probeHosts = probeHosts ?? defaultProbeHosts;

  /// The hosts the check uses. One host that answers is enough.
  static const defaultProbeHosts = <String>[
    'www.formula1.com',
    'www.baidu.com',
  ];

  final List<String> probeHosts;
  final Duration probeTimeout;
  final Duration checkInterval;
  final NetworkHostProbe? probe;

  NetworkReachability _reachability = NetworkReachability.unknown;
  Timer? _timer;
  bool _checking = false;
  bool _disposed = false;

  NetworkReachability get reachability => _reachability;

  /// True when the device is known to be offline.
  bool get isOffline => _reachability == NetworkReachability.offline;

  /// True when the device is known to be online.
  bool get isOnline => _reachability == NetworkReachability.online;

  /// Starts the periodic check and runs the first one right away.
  void start() {
    _timer?.cancel();
    _timer = Timer.periodic(checkInterval, (_) => check());
    unawaited(check());
  }

  /// Stops the periodic check.
  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  /// Checks the network right now.
  ///
  /// The result is published only when it changed, so the pages do not
  /// rebuild for a check that says the same thing.
  Future<void> check() async {
    if (_checking || _disposed) return;
    _checking = true;
    final reachable = await _probeHosts();
    _checking = false;
    if (_disposed) return;
    if (_reachability == reachable) return;
    _reachability = reachable;
    notifyListeners();
  }

  /// Records that a request of the application failed because the
  /// network was not there.
  void reportOffline() {
    if (_disposed || _reachability == NetworkReachability.offline) return;
    _reachability = NetworkReachability.offline;
    notifyListeners();
  }

  /// Records that a request of the application answered.
  void reportOnline() {
    if (_disposed || _reachability == NetworkReachability.online) return;
    _reachability = NetworkReachability.online;
    notifyListeners();
  }

  Future<NetworkReachability> _probeHosts() async {
    for (final host in probeHosts) {
      if (await _probeHost(host)) return NetworkReachability.online;
    }
    return NetworkReachability.offline;
  }

  Future<bool> _probeHost(String host) async {
    final check = probe;
    if (check != null) return check(host);
    final client = HttpClient()..connectionTimeout = probeTimeout;
    try {
      // A request without a body answers fast. Any answer proves that the
      // device can reach the internet, even when the page says that it does
      // not know the address.
      final request = await client
          .headUrl(Uri.parse('https://$host/'))
          .timeout(probeTimeout);
      final response = await request.close().timeout(probeTimeout);
      response.listen(
        (_) {},
        onError: (_) {},
        cancelOnError: true,
      );
      return true;
    } on Object {
      return false;
    } finally {
      client.close(force: true);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    stop();
    super.dispose();
  }
}