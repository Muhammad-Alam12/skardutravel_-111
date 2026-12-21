import 'package:skardu_travel/core/utils/result.dart';

import '../entities/offer.dart';

abstract class OffersRepository {
  /// Live deals (optionally for one listing).
  Future<Result<List<Offer>>> live({String? targetType, int? targetId});
  /// My offers (admin: every offer).
  Future<Result<List<Offer>>> mine();
  Future<Result<Offer>> create(OfferInput input);
  Future<Result<Offer>> update(int id, OfferInput input);
  Future<Result<void>> delete(int id);
}
