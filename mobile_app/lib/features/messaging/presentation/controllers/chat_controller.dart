import 'dart:async';

import 'package:get/get.dart';
import 'package:skardu_travel/core/network/realtime_service.dart';
import 'package:skardu_travel/core/offline/offline_queue.dart';
import 'package:skardu_travel/core/utils/id.dart';
import 'package:skardu_travel/core/utils/json.dart';
import 'package:skardu_travel/core/widgets/snack.dart';
import 'package:skardu_travel/features/auth/presentation/controllers/session_controller.dart';
import 'package:skardu_travel/features/bookings/domain/entities/booking.dart';

import '../../data/models/message_models.dart';
import '../../domain/entities/message.dart';
import '../../domain/usecases/messaging_usecases.dart';

/// Chat between a traveler and the partner of one booking.
class ChatController extends GetxController {
  ChatController(this._history, this._send, this._session, this._realtime, this._queue);
  final GetChatHistory _history;
  final SendChatMessage _send;
  final SessionController _session;
  final RealtimeService _realtime;
  final OfflineQueueService _queue;

  late final int bookingId;
  String title = 'chat';
  final messages = <ChatMessage>[].obs;
  final loading = false.obs;
  final error = RxnString();
  StreamSubscription<Map<String, dynamic>>? _rt;
  StreamSubscription<Map<String, dynamic>>? _delivered;

  int get myId => _session.user.value?.id ?? 0;

  @override
  void onInit() {
    super.onInit();
    final a = Get.arguments;
    if (a is Booking) {
      bookingId = a.id;
      title = a.title.isNotEmpty ? a.title : a.code;
    } else {
      bookingId = a is int ? a : 0;
      title = 'Booking #$bookingId';
    }
    load();
    _realtime.connect();
    _rt = _realtime.ofType('message').listen((e) {
      if (asInt(e['booking_id']) != bookingId) return;
      final m = MessageMapper.message(e);
      if (messages.any((x) => x.id == m.id && m.id != 0)) return;
      messages.add(m);
    });
    _delivered = _queue.delivered.listen((e) {
      if (e['kind'] == QueueKind.chat) load(silent: true);
    });
  }

  Future<void> load({bool silent = false}) async {
    if (!silent) loading.value = true;
    error.value = null;
    final r = await _history(bookingId);
    loading.value = false;
    r.fold((f) {
      if (messages.isEmpty) error.value = f.message;
    }, messages.assignAll);
  }

  Future<void> send(String text) async {
    final body = text.trim();
    if (body.isEmpty) return;
    final r = await _send(SendMessageParams(bookingId: bookingId, body: body, senderId: myId, clientRef: newClientRef()));
    r.fold((f) => Snack.error(f.message), (m) {
      if (!messages.any((x) => x.id == m.id && m.id != 0)) messages.add(m);
      if (m.pending) Snack.info('Queued: will send when online');
    });
  }

  @override
  void onClose() {
    _rt?.cancel();
    _delivered?.cancel();
    super.onClose();
  }
}
