import 'package:skardu_travel/core/utils/result.dart';

import '../entities/review.dart';

abstract class FeedbackRepository {
  Future<Result<List<Review>>> reviews(String targetType, int targetId);
  Future<Result<void>> addReview(int bookingId, int rating, String comment);
  Future<Result<void>> reply(int reviewId, String reply);
  Future<Result<List<Favorite>>> favorites();
  Future<Result<void>> setFavorite(String type, int id, bool favorite);
}
