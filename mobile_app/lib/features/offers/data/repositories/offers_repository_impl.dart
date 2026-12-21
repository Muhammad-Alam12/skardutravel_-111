import 'package:skardu_travel/core/utils/result.dart';

import '../../domain/entities/offer.dart';
import '../../domain/repositories/offers_repository.dart';
import '../datasources/offers_remote_data_source.dart';

class OffersRepositoryImpl implements OffersRepository {
  OffersRepositoryImpl(this._remote);
  final OffersRemoteDataSource _remote;

  @override
  Future<Result<List<Offer>>> live({String? targetType, int? targetId}) =>
      guard(() => _remote.live(targetType: targetType, targetId: targetId));

  @override
  Future<Result<List<Offer>>> mine() => guard(_remote.mine);

  @override
  Future<Result<Offer>> create(OfferInput input) => guard(() => _remote.create(input.toJson()));

  @override
  Future<Result<Offer>> update(int id, OfferInput input) {
    final body = input.toJson()
      ..remove('target_type')
      ..remove('target_id');
    return guard(() => _remote.update(id, body));
  }

  @override
  Future<Result<void>> delete(int id) => guard(() => _remote.delete(id));
}
