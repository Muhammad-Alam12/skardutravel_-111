import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';

import '../network/api_client.dart';
import '../network/realtime_service.dart';
import '../storage/local_storage.dart';
import '../utils/json.dart';

/// Phone notifications (free, no Firebase needed):
/// - booking updates, driver offers and admin broadcasts that arrive on the websocket,
/// - chat messages,
/// - road and pass status changes (checked every 30 minutes while the app is running).
/// Firebase Cloud Messaging can be added later for alerts while the app is fully closed.
class NotificationService extends GetxService {
  NotificationService(this._realtime, this._api, this._storage);
  final RealtimeService _realtime;
  final ApiClient _api;
  final LocalStorage _storage;

  final _plugin = FlutterLocalNotificationsPlugin();
  StreamSubscription<Map<String, dynamic>>? _sub;
  Timer? _roadTimer;
  bool _ready = false;
  int _id = 0;

  static const _kEnabled = 'notifications_enabled';
  static const _kRoads = 'notified_road_states';

  bool get enabled => _storage.read(_kEnabled) != false;
  Future<void> setEnabled(bool v) => _storage.write(_kEnabled, v);

  static const _channel = AndroidNotificationDetails(
    'skardu_updates',
    'Trip updates',
    channelDescription: 'Bookings, messages, driver offers and road alerts',
    importance: Importance.high,
    priority: Priority.high,
  );

  Future<NotificationService> init() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return this;
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
      );
      await _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      _ready = true;
    } catch (_) {
      _ready = false;
    }
    _sub = _realtime.events.listen(_onEvent);
    _roadTimer = Timer.periodic(const Duration(minutes: 30), (_) => checkRoads());
    Future<void>.delayed(const Duration(seconds: 20), checkRoads);
    return this;
  }

  Future<void> show(String title, String body) async {
    if (!_ready || !enabled) return;
    try {
      await _plugin.show(
        id: _id++ % 100000,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(android: _channel),
      );
    } catch (_) {}
  }

  void _onEvent(Map<String, dynamic> e) {
    switch (e['type']) {
      case 'notification':
        show(asString(e['title'], 'Skardu Travel'), asString(e['body']));
      case 'message':
        show('New message', asString(e['body']));
    }
  }

  /// Notifies when a road or pass changes status (e.g. "Babusar Pass: closed -> open").
  Future<void> checkRoads() async {
    try {
      final roads = asMapList(await _api.get('/roads'));
      final prev = asMap(_storage.read(_kRoads));
      final now = {for (final r in roads) asString(r['road_name']): asString(r['status'])};
      if (prev.isNotEmpty) {
        for (final entry in now.entries) {
          final before = prev[entry.key]?.toString();
          if (before != null && before != entry.value) {
            show('Road update: ${entry.key}', 'Now ${entry.value} (was $before)');
          }
        }
      }
      await _storage.write(_kRoads, now);
    } catch (_) {}
  }

  @override
  void onClose() {
    _sub?.cancel();
    _roadTimer?.cancel();
    super.onClose();
  }
}
