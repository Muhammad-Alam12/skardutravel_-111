import 'dart:async';

import 'package:get/get.dart';
import 'package:skardu_travel/core/network/realtime_service.dart';
import 'package:skardu_travel/core/usecase/usecase.dart';

import '../../data/models/message_models.dart';
import '../../domain/entities/message.dart';
import '../../domain/repositories/messaging_repository.dart';
import '../../domain/usecases/messaging_usecases.dart';

class NotificationsController extends GetxController {
  NotificationsController(this._get, this._repo, this._realtime);
  final GetNotifications _get;
  final MessagingRepository _repo;
  final RealtimeService _realtime;

  final items = <AppNotification>[].obs;
  final loading = false.obs;
  final error = RxnString();
  StreamSubscription<Map<String, dynamic>>? _sub;

  int get unread => items.where((n) => !n.isRead).length;

  @override
  void onInit() {
    super.onInit();
    load();
    _sub = _realtime.ofType('notification').listen((e) => items.insert(0, MessageMapper.notification(e)));
  }

  Future<void> load() async {
    loading.value = true;
    error.value = null;
    final r = await _get(const NoParams());
    loading.value = false;
    r.fold((f) => error.value = f.message, items.assignAll);
  }

  Future<void> markRead(AppNotification n) async {
    if (n.isRead) return;
    final r = await _repo.markRead(n.id);
    r.fold((_) {}, (_) {
      final i = items.indexOf(n);
      if (i >= 0) {
        items[i] = AppNotification(id: n.id, title: n.title, body: n.body, data: n.data, isRead: true, createdAt: n.createdAt);
      }
    });
  }

  Future<void> markAll() async {
    final r = await _repo.markAllRead();
    r.fold((_) {}, (_) => load());
  }

  @override
  void onClose() {
    _sub?.cancel();
    super.onClose();
  }
}
