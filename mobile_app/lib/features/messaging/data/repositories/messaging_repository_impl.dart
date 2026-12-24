import 'package:skardu_travel/core/error/exceptions.dart';
import 'package:skardu_travel/core/offline/offline_queue.dart';
import 'package:skardu_travel/core/utils/json.dart';
import 'package:skardu_travel/core/utils/result.dart';

import '../../domain/entities/message.dart';
import '../../domain/repositories/messaging_repository.dart';
import '../datasources/messaging_remote_data_source.dart';

class MessagingRepositoryImpl implements MessagingRepository {
  MessagingRepositoryImpl(this._remote, this._queue);
  final MessagingRemoteDataSource _remote;
  final OfflineQueueService _queue;

  List<ChatMessage> _pending(int bookingId) => _queue
      .itemsOf(QueueKind.chat)
      .where((e) => e['path'] == '/chat/$bookingId')
      .map((e) {
        final p = asMap(e['payload']);
        return ChatMessage(
          id: 0,
          bookingId: bookingId,
          senderId: asInt(p['sender_id']),
          receiverId: 0,
          body: asString(p['body']),
          clientRef: asStringOrNull(e['client_ref']),
          createdAt: asDateTime(e['queued_at']),
          pending: true,
        );
      })
      .toList();

  @override
  Future<Result<List<ChatMessage>>> history(int bookingId) => guard(() async {
        try {
          final list = await _remote.history(bookingId);
          final refs = list.map((m) => m.clientRef).whereType<String>().toSet();
          return [...list, ..._pending(bookingId).where((p) => !refs.contains(p.clientRef))];
        } on NetworkException {
          final pending = _pending(bookingId);
          if (pending.isEmpty) rethrow;
          return pending;
        }
      });

  @override
  Future<Result<ChatMessage>> send(int bookingId, String body, {required int senderId, required String clientRef}) =>
      guard(() async {
        final payload = {'body': body, 'client_ref': clientRef};
        try {
          return await _remote.send(bookingId, payload);
        } on NetworkException {
          // sender_id is only kept locally to draw the bubble; the server ignores unknown fields.
          await _queue.enqueue(QueueKind.chat, {...payload, 'sender_id': senderId}, path: '/chat/$bookingId');
          return ChatMessage(
            id: 0,
            bookingId: bookingId,
            senderId: senderId,
            receiverId: 0,
            body: body,
            clientRef: clientRef,
            createdAt: DateTime.now(),
            pending: true,
          );
        }
      });

  @override
  Future<Result<List<Conversation>>> conversations() => guard(_remote.conversations);

  @override
  Future<Result<List<AppNotification>>> notifications() => guard(_remote.notifications);

  @override
  Future<Result<void>> markRead(int id) => guard(() => _remote.markRead(id));

  @override
  Future<Result<void>> markAllRead() => guard(_remote.markAllRead);
}
