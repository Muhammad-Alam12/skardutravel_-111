class Review {
  final int id;
  final int rating;
  final String comment;
  final String? reply;
  final String? userName;
  final DateTime? createdAt;
  const Review({required this.id, required this.rating, this.comment = '', this.reply, this.userName, this.createdAt});
}

class Favorite {
  final String itemType;
  final int itemId;
  const Favorite(this.itemType, this.itemId);

  String get key => '$itemType:$itemId';
}
