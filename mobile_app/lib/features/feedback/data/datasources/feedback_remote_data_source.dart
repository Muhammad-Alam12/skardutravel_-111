import 'package:skardu_travel/core/network/api_client.dart';
import 'package:skardu_travel/core/utils/json.dart';

import '../../domain/entities/review.dart';
import '../models/review_model.dart';

abstract class FeedbackRemoteDataSource {
  Future<List<ReviewModel>> reviews(String targetType, int targetId);
  Future<void> addReview(int bookingId, int rating, String comment);
  Future<void> reply(int reviewId, String reply);
  Future<List<Favorite>> favorites();
  Future<void> addFavorite(String type, int id);
  Future<void> removeFavorite(String type, int id);
}

class FeedbackRemoteDataSourceImpl implements FeedbackRemoteDataSource {
  FeedbackRemoteDataSourceImpl(this._api);
  final ApiClient _api;

  @override
  Future<List<ReviewModel>> reviews(String targetType, int targetId) async =>
      asMapList(await _api.get('/reviews', query: {'target_type': targetType, 'target_id': targetId}))
          .map(ReviewModel.fromJson)
          .toList();

  @override
  Future<void> addReview(int bookingId, int rating, String comment) async =>
      _api.post('/reviews', body: {'booking_id': bookingId, 'rating': rating, 'comment': comment});

  @override
  Future<void> reply(int reviewId, String reply) async => _api.post('/reviews/$reviewId/reply', body: {'reply': reply});

  @override
  Future<List<Favorite>> favorites() async => asMapList(await _api.get('/favorites')).map(favoriteFromJson).toList();

  @override
  Future<void> addFavorite(String type, int id) async => _api.post('/favorites', body: {'item_type': type, 'item_id': id});

  @override
  Future<void> removeFavorite(String type, int id) async => _api.delete('/favorites/$type/$id');
}
