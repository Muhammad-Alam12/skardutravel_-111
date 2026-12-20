import 'package:skardu_travel/core/utils/json.dart';

import '../../domain/entities/message.dart';

class MessageMapper {
  MessageMapper._();

  static ChatMessage message(Map<String, dynamic> j, {bool pending = false}) => ChatMessage(
        id: asInt(j['id']),
        bookingId: asIntOrNull(j['booking_id']),
        senderId: asInt(j['sender_id']),
        receiverId: asInt(j['receiver_id']),
        body: asString(j['body']),
        clientRef: asStringOrNull(j['client_ref']),
        isRead: asBool(j['is_read']),
        createdAt: asDateTime(j['created_at']),
        pending: pending,
      );

  static AppNotification notification(Map<String, dynamic> j) => AppNotification(
        id: asInt(j['id']),
        title: asString(j['title']),
        body: asString(j['body']),
        data: asMap(j['data']),
        isRead: asBool(j['is_read']),
        createdAt: asDateTime(j['created_at']),
      );
}
