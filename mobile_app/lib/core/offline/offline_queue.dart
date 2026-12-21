import 'dart:async';

import 'package:get/get.dart';

import '../error/exceptions.dart';
import '../network/api_client.dart';
import '../network/network_info.dart';
import '../storage/local_storage.dart';

/// Kinds of requests that can be queued while offline.
class QueueKind {
  static const booking = 'booking';
  static const chat = 'chat';
}

/// Stores booking-create and chat-send requests with a `client_ref` while offline and
/// replays them when connectivity returns. The backend de-duplicates by client_ref,
/// so retrying is safe.
class OfflineQueueService extends GetxService {
  OfflineQueueService(this._storage, this._api, this._network);

  final LocalStorage _storage;
  final ApiClient _api;
  final NetworkInfoImpl _network;

  final pending = 0.obs;
  final _flushed = StreamController<Map<String, dynamic>>.broadcast();
  bool _flushing = false;
  Worker? _worker;

  /// Emits each item after it was delivered: {kind, client_ref, response}.
  Stream<Map<String, dynamic>> get delivered => _flushed.stream;

  List<Map<String, dynamic>> itemsOf(String kind) =>
      _storage.offlineQueue.where((e) => e['kind'] == kind).toList();

  @override
  void onInit() {
    super.onInit();
    pending.value = _storage.offlineQueue.length;
    _worker = ever<bool>(_network.online, (isOnline) {
      if (isOnline) flush();
    });
  }

  Future<void> enqueue(String kind, Map<String, dynamic> payload, {String? path}) async {
    final items = _storage.offlineQueue;
    items.add({
      'kind': kind,
      'path': path,
      'payload': payload,
      'client_ref': payload['client_ref'],
      'queued_at': DateTime.now().toIso8601String(),
    });
    await _storage.saveOfflineQueue(items);
    pending.value = items.length;
  }

  Future<void> flush() async {
    if (_flushing) return;
    _flushing = true;
    try {
      final items = _storage.offlineQueue;
      final remaining = <Map<String, dynamic>>[];
      for (var i = 0; i < items.length; i++) {
        final item = items[i];
        try {
          final path = item['path']?.toString() ??
              (item['kind'] == QueueKind.booking ? '/bookings' : '');
          if (path.isEmpty) continue;
          final res = await _api.post(path, body: item['payload']);
          _flushed.add({'kind': item['kind'], 'client_ref': item['client_ref'], 'response': res});
        } on NetworkException {
          remaining.addAll(items.sublist(i));
          break;
        } on ServerException catch (e) {
          // 4xx means the request itself is bad: drop it. 5xx: keep for later.
          if ((e.statusCode ?? 500) >= 500) remaining.add(item);
        }
      }
      await _storage.saveOfflineQueue(remaining);
      pending.value = remaining.length;
    } finally {
      _flushing = false;
    }
  }

  /// After sign-out the stored queue is wiped; reflect that in the badge.
  void reset() => pending.value = 0;

  @override
  void onClose() {
    _worker?.dispose();
    _flushed.close();
    super.onClose();
  }
}
