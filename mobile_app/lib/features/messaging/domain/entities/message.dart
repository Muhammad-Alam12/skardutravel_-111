class ChatMessage {
  final int id;
  final int? bookingId;
  final int senderId;
  final int receiverId;
  final String body;
  final String? clientRef;
  final bool isRead;
  final DateTime? createdAt;

  /// Saved on the device while offline, or on its way to the server.
  final bool pending;

  /// Sending failed (not a network problem): shown with "tap to retry".
  final bool failed;

  /// Who wrote it ("Support Desk", "user" / "host" / "support" / "admin"), from the server.
  final String? senderName;
  final String? senderRole;

  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.body,
    this.bookingId,
    this.clientRef,
    this.isRead = false,
    this.createdAt,
    this.pending = false,
    this.failed = false,
    this.senderName,
    this.senderRole,
  });

  bool get fromStaff => senderRole == 'admin' || senderRole == 'support';

  ChatMessage copyWith({bool? pending, bool? failed}) => ChatMessage(
        id: id,
        senderId: senderId,
        receiverId: receiverId,
        body: body,
        bookingId: bookingId,
        clientRef: clientRef,
        isRead: isRead,
        createdAt: createdAt,
        pending: pending ?? this.pending,
        failed: failed ?? this.failed,
        senderName: senderName,
        senderRole: senderRole,
      );
}

/// One booking conversation in the "Messages" list.
class Conversation {
  final int bookingId;
  final String code;
  final String title;
  final String type;
  final String? otherName;
  final String? travelerName;
  final String lastMessage;
  final DateTime? lastAt;
  final int unread;
  const Conversation({
    required this.bookingId,
    required this.title,
    this.code = '',
    this.type = '',
    this.otherName,
    this.travelerName,
    this.lastMessage = '',
    this.lastAt,
    this.unread = 0,
  });
}

class AppNotification {
  final int id;
  final String title;
  final String body;
  final Map<String, dynamic> data;
  final bool isRead;
  final DateTime? createdAt;
  const AppNotification({required this.id, required this.title, required this.body, this.data = const {}, this.isRead = false, this.createdAt});
}
