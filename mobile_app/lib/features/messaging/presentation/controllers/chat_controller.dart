import 'dart:async';

import 'package:get/get.dart';
import 'package:skardu_travel/core/network/realtime_service.dart';
import 'package:skardu_travel/core/offline/offline_queue.dart';
import 'package:skardu_travel/core/usecase/usecase.dart';
import 'package:skardu_travel/core/utils/id.dart';
import 'package:skardu_travel/core/utils/json.dart';
import 'package:skardu_travel/features/auth/presentation/controllers/session_controller.dart';
import 'package:skardu_travel/features/bookings/domain/entities/booking.dart';

import '../../data/models/message_models.dart';
import '../../domain/entities/message.dart';
import '../../domain/usecases/messaging_usecases.dart';

/// Chat of one booking: the traveler, the host / driver / guide, and the Skardu Travel team.
///
/// Opens with a [Booking], a booking id, or `{'booking_id': id, 'title': '...'}` (the Messages list).
/// While open it refreshes every [pollEvery] (plus live websocket messages when connected).
/// Sending is optimistic: the bubble shows at once as "sending", then "sent", or "failed, tap to retry".
class ChatController extends GetxController {
  ChatController(this._history, this._send, this._session, this._realtime, this._queue,
      {this.pollEvery = const Duration(seconds: 5)});
  final GetChatHistory _history;
  final SendChatMessage _send;
  final SessionController _session;
  final RealtimeService _realtime;
  final OfflineQueueService _queue;
  final Duration pollEvery;

  late final int bookingId;
  String title = 'chat';
  final messages = <ChatMessage>[].obs;
  final loading = false.obs;
  final error = RxnString();
  StreamSubscription<Map<String, dynamic>>? _rt;
  StreamSubscription<Map<String, dynamic>>? _delivered;
  Timer? _poll;
  bool _loadingNow = false;

  /// Messages typed here that the server has not confirmed yet (sending or failed), by client ref.
  final Map<String, ChatMessage> _local = {};

  int get myId => _session.user.value?.id ?? 0;

  @override
  void onInit() {
    super.onInit();
    final a = Get.arguments;
    if (a is Booking) {
      bookingId = a.id;
      title = a.title.isNotEmpty ? a.title : a.code;
    } else if (a is Map) {
      bookingId = asInt(a['booking_id']);
      title = asString(a['title'], 'Booking #$bookingId');
    } else {
      bookingId = a is int ? a : 0;
      title = 'Booking #$bookingId';
    }
    load();
    try {
      _realtime.connect();
      _rt = _realtime.ofType('message').listen((e) {
        if (asInt(e['booking_id']) != bookingId) return;
        _merge([...messages.where((m) => m.id != 0), MessageMapper.message(e)]);
      });
      _delivered = _queue.delivered.listen((e) {
        if (e['kind'] == QueueKind.chat) load(silent: true);
      });
    } catch (_) {}
    if (pollEvery > Duration.zero) {
      _poll = Timer.periodic(pollEvery, (_) => load(silent: true));
    }
  }

  /// Server messages (sorted) followed by our own unconfirmed ones.
  void _merge(List<ChatMessage> server) {
    final byId = <int, ChatMessage>{};
    final noId = <ChatMessage>[];
    for (final m in server) {
      if (m.id == 0) {
        noId.add(m);
      } else {
        byId[m.id] = m;
      }
    }
    final list = byId.values.toList()
      ..sort((a, b) {
        final c = (a.createdAt ?? DateTime(0)).compareTo(b.createdAt ?? DateTime(0));
        return c != 0 ? c : a.id.compareTo(b.id);
      });
    final confirmed = list.map((m) => m.clientRef).whereType<String>().toSet();
    _local.removeWhere((ref, _) => confirmed.contains(ref));
    final queued = noId.where(
        (m) => m.clientRef == null || (!confirmed.contains(m.clientRef) && !_local.containsKey(m.clientRef)));
    messages.assignAll([...list, ...queued, ..._local.values]);
  }

  Future<void> load({bool silent = false}) async {
    if (_loadingNow) return;
    _loadingNow = true;
    if (!silent) loading.value = true;
    if (!silent) error.value = null;
    final r = await _history(bookingId);
    _loadingNow = false;
    loading.value = false;
    r.fold((f) {
      if (messages.isEmpty && !silent) error.value = f.message;
    }, (list) {
      error.value = null;
      _merge(list);
    });
  }

  Future<void> send(String text) async {
    final body = text.trim();
    if (body.isEmpty) return;
    final ref = newClientRef();
    final draft = ChatMessage(
      id: 0,
      bookingId: bookingId,
      senderId: myId,
      receiverId: 0,
      body: body,
      clientRef: ref,
      createdAt: DateTime.now(),
      pending: true,
      senderName: _session.user.value?.fullName,
    );
    _local[ref] = draft;
    messages.add(draft);
    await _deliver(draft);
  }

  /// Sends a failed message again (same client ref, so the server never stores it twice).
  Future<void> retry(ChatMessage m) async {
    final ref = m.clientRef;
    if (ref == null) return;
    final again = m.copyWith(pending: true, failed: false);
    _local[ref] = again;
    _replace(ref, again);
    await _deliver(again);
  }

  Future<void> _deliver(ChatMessage draft) async {
    final ref = draft.clientRef!;
    final r = await _send(SendMessageParams(bookingId: bookingId, body: draft.body, senderId: myId, clientRef: ref));
    r.fold((f) {
      final failed = draft.copyWith(pending: false, failed: true);
      _local[ref] = failed;
      _replace(ref, failed);
    }, (m) {
      if (m.pending) {
        // offline: kept in the offline queue and sent automatically later
        _local[ref] = m;
        _replace(ref, m);
      } else {
        _local.remove(ref);
        _merge([...messages.where((x) => x.id != 0), m]);
      }
    });
  }

  void _replace(String ref, ChatMessage m) {
    final i = messages.indexWhere((x) => x.clientRef == ref);
    if (i >= 0) {
      messages[i] = m;
    } else {
      messages.add(m);
    }
  }

  @override
  void onClose() {
    _poll?.cancel();
    _rt?.cancel();
    _delivered?.cancel();
    super.onClose();
  }
}

/// The "Messages" list: every booking conversation with its last message and unread count.
class ConversationsController extends GetxController {
  ConversationsController(this._get, {this.pollEvery = const Duration(seconds: 15)});
  final GetConversations _get;
  final Duration pollEvery;

  final items = <Conversation>[].obs;
  final loading = false.obs;
  final error = RxnString();
  Timer? _poll;

  int get unreadTotal => items.fold(0, (a, c) => a + c.unread);

  @override
  void onInit() {
    super.onInit();
    load();
    if (pollEvery > Duration.zero) _poll = Timer.periodic(pollEvery, (_) => load(silent: true));
  }

  Future<void> load({bool silent = false}) async {
    if (!silent) loading.value = true;
    final r = await _get(const NoParams());
    loading.value = false;
    r.fold((f) {
      if (!silent) error.value = f.message;
    }, (list) {
      error.value = null;
      items.assignAll(list);
    });
  }

  @override
  void onClose() {
    _poll?.cancel();
    super.onClose();
  }
}
