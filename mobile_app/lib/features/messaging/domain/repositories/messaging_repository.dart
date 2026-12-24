import 'package:skardu_travel/core/utils/result.dart';

import '../entities/message.dart';

abstract class MessagingRepository {
  /// Server history plus messages still waiting in the offline queue.
  Future<Result<List<ChatMessage>>> history(int bookingId);

  /// Online: sends now. Offline: queues with [clientRef] and returns a pending message.
  Future<Result<ChatMessage>> send(int bookingId, String body, {required int senderId, required String clientRef});

  /// Every booking conversation this user can read, newest first, with unread counts.
  Future<Result<List<Conversation>>> conversations();

  Future<Result<List<AppNotification>>> notifications();
  Future<Result<void>> markRead(int id);
  Future<Result<void>> markAllRead();
}
