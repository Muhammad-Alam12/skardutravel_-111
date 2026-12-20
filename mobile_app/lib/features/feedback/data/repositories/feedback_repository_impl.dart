import 'package:skardu_travel/core/utils/result.dart';

import '../../domain/entities/review.dart';
import '../../domain/repositories/feedback_repository.dart';
import '../datasources/feedback_remote_data_source.dart';

class FeedbackRepositoryImpl implements FeedbackRepository {
  FeedbackRepositoryImpl(this._remote);
  final FeedbackRemoteDataSource _remote;

  @override
  Future<Result<List<Review>>> reviews(String targetType, int targetId) => guard(() => _remote.reviews(targetType, targetId));

  @override
  Future<Result<void>> addReview(int bookingId, int rating, String comment) =>
      guard(() => _remote.addReview(bookingId, rating, comment));

  @override
  Future<Result<void>> reply(int reviewId, String reply) => guard(() => _remote.reply(reviewId, reply));

  @override
  Future<Result<List<Favorite>>> favorites() => guard(_remote.favorites);

  @override
  Future<Result<void>> setFavorite(String type, int id, bool favorite) =>
      guard(() => favorite ? _remote.addFavorite(type, id) : _remote.removeFavorite(type, id));
}
