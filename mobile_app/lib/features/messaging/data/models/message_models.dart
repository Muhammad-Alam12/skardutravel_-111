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
        senderName: asStringOrNull(j['sender_name']),
        senderRole: asStringOrNull(j['sender_role']),
      );

  static Conversation conversation(Map<String, dynamic> j) => Conversation(
        bookingId: asInt(j['booking_id']),
        code: asString(j['code']),
        title: asString(j['title'], 'Booking'),
        type: asString(j['type']),
        otherName: asStringOrNull(j['other_name']),
        travelerName: asStringOrNull(j['traveler_name']),
        lastMessage: asString(j['last_message']),
        lastAt: asDateTime(j['last_at']),
        unread: asInt(j['unread']),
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
