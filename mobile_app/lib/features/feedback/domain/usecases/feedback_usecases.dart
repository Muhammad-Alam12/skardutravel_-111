import 'package:skardu_travel/core/error/failures.dart';
import 'package:skardu_travel/core/usecase/usecase.dart';
import 'package:skardu_travel/core/utils/result.dart';

import '../entities/review.dart';
import '../repositories/feedback_repository.dart';

class ReviewTarget {
  final String type;
  final int id;
  const ReviewTarget(this.type, this.id);
}

class GetReviews extends UseCase<List<Review>, ReviewTarget> {
  const GetReviews(this._repo);
  final FeedbackRepository _repo;
  @override
  Future<Result<List<Review>>> call(ReviewTarget params) => _repo.reviews(params.type, params.id);
}

class NewReview {
  final int bookingId;
  final int rating;
  final String comment;
  const NewReview(this.bookingId, this.rating, this.comment);
}

class AddReview extends UseCase<void, NewReview> {
  const AddReview(this._repo);
  final FeedbackRepository _repo;
  @override
  Future<Result<void>> call(NewReview params) {
    if (params.rating < 1 || params.rating > 5) {
      return Future.value(const Err<void>(UnknownRating()));
    }
    return _repo.addReview(params.bookingId, params.rating, params.comment);
  }
}

class UnknownRating extends ValidationFailure {
  const UnknownRating() : super('Rating must be between 1 and 5');
}

class ToggleFavorite extends UseCase<void, (Favorite, bool)> {
  const ToggleFavorite(this._repo);
  final FeedbackRepository _repo;
  @override
  Future<Result<void>> call((Favorite, bool) params) => _repo.setFavorite(params.$1.itemType, params.$1.itemId, params.$2);
}
