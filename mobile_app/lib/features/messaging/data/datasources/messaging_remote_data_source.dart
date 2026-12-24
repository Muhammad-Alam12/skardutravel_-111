import 'package:skardu_travel/core/network/api_client.dart';
import 'package:skardu_travel/core/utils/json.dart';

import '../../domain/entities/message.dart';
import '../models/message_models.dart';

class MessagingRemoteDataSource {
  MessagingRemoteDataSource(this._api);
  final ApiClient _api;

  Future<List<ChatMessage>> history(int bookingId) async =>
      asMapList(await _api.get('/chat/$bookingId')).map((m) => MessageMapper.message(m)).toList();

  Future<ChatMessage> send(int bookingId, Map<String, dynamic> body) async =>
      MessageMapper.message(asMap(await _api.post('/chat/$bookingId', body: body)));

  Future<List<Conversation>> conversations() async =>
      asMapList(await _api.get('/chats')).map(MessageMapper.conversation).toList();

  Future<List<AppNotification>> notifications() async =>
      asMapList(await _api.get('/notifications')).map(MessageMapper.notification).toList();

  Future<void> markRead(int id) async => _api.post('/notifications/$id/read');

  Future<void> markAllRead() async => _api.post('/notifications/read-all');
}
