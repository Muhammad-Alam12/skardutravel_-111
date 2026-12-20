class ChatMessage {
  final int id;
  final int? bookingId;
  final int senderId;
  final int receiverId;
  final String body;
  final String? clientRef;
  final bool isRead;
  final DateTime? createdAt;

  /// Saved on the device while offline, not yet delivered.
  final bool pending;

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
