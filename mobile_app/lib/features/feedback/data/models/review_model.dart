import 'package:skardu_travel/core/utils/json.dart';

import '../../domain/entities/review.dart';

class ReviewModel extends Review {
  const ReviewModel({required super.id, required super.rating, super.comment, super.reply, super.userName, super.createdAt});

  factory ReviewModel.fromJson(Map<String, dynamic> j) => ReviewModel(
        id: asInt(j['id']),
        rating: asInt(j['rating'], 5),
        comment: asString(j['comment']),
        reply: asStringOrNull(j['reply']),
        userName: asStringOrNull(j['author_name'] ?? j['user_name'] ?? j['author']),
        createdAt: asDateTime(j['created_at']),
      );
}

Favorite favoriteFromJson(Map<String, dynamic> j) => Favorite(asString(j['item_type']), asInt(j['item_id']));
