import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get/get.dart';

abstract class NetworkInfo {
  Future<bool> get isConnected;
}

/// Connectivity watcher. `online` is reactive so widgets can show an offline banner.
class NetworkInfoImpl extends GetxService implements NetworkInfo {
  NetworkInfoImpl([Connectivity? connectivity]) : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;
  final online = true.obs;
  StreamSubscription<List<ConnectivityResult>>? _sub;

  static bool _hasNetwork(List<ConnectivityResult> r) =>
      r.any((e) => e != ConnectivityResult.none);

  @override
  void onInit() {
    super.onInit();
    _connectivity.checkConnectivity().then((r) => online.value = _hasNetwork(r));
    _sub = _connectivity.onConnectivityChanged.listen((r) => online.value = _hasNetwork(r));
  }

  @override
  Future<bool> get isConnected async {
    final r = await _connectivity.checkConnectivity();
    online.value = _hasNetwork(r);
    return online.value;
  }

  @override
  void onClose() {
    _sub?.cancel();
    super.onClose();
  }
}
