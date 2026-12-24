import 'package:skardu_travel/core/error/failures.dart';
import 'package:skardu_travel/core/usecase/usecase.dart';
import 'package:skardu_travel/core/utils/result.dart';

import '../entities/message.dart';
import '../repositories/messaging_repository.dart';

class GetChatHistory extends UseCase<List<ChatMessage>, int> {
  const GetChatHistory(this._repo);
  final MessagingRepository _repo;
  @override
  Future<Result<List<ChatMessage>>> call(int bookingId) => _repo.history(bookingId);
}

class SendMessageParams {
  final int bookingId;
  final String body;
  final int senderId;
  final String clientRef;
  const SendMessageParams({required this.bookingId, required this.body, required this.senderId, required this.clientRef});
}

class SendChatMessage extends UseCase<ChatMessage, SendMessageParams> {
  const SendChatMessage(this._repo);
  final MessagingRepository _repo;
  @override
  Future<Result<ChatMessage>> call(SendMessageParams p) {
    final body = p.body.trim();
    if (body.isEmpty) return Future.value(const Err(ValidationFailure('Message is empty')));
    return _repo.send(p.bookingId, body, senderId: p.senderId, clientRef: p.clientRef);
  }
}

class GetNotifications extends UseCase<List<AppNotification>, NoParams> {
  const GetNotifications(this._repo);
  final MessagingRepository _repo;
  @override
  Future<Result<List<AppNotification>>> call(NoParams p) => _repo.notifications();
}

class GetConversations extends UseCase<List<Conversation>, NoParams> {
  const GetConversations(this._repo);
  final MessagingRepository _repo;
  @override
  Future<Result<List<Conversation>>> call(NoParams p) => _repo.conversations();
}
