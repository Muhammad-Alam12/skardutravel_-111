import 'package:skardu_travel/core/error/failures.dart';
import 'package:skardu_travel/core/usecase/usecase.dart';
import 'package:skardu_travel/core/utils/result.dart';

import '../entities/offer.dart';
import '../repositories/offers_repository.dart';

class GetLiveOffers extends UseCase<List<Offer>, NoParams> {
  const GetLiveOffers(this._repo);
  final OffersRepository _repo;
  @override
  Future<Result<List<Offer>>> call(NoParams params) => _repo.live();
}

class GetMyOffers extends UseCase<List<Offer>, NoParams> {
  const GetMyOffers(this._repo);
  final OffersRepository _repo;
  @override
  Future<Result<List<Offer>>> call(NoParams params) => _repo.mine();
}

class SaveOfferParams {
  final OfferInput input;
  final int? id;
  final bool isAdmin;
  const SaveOfferParams(this.input, {this.id, this.isAdmin = false});
}

/// Validates locally, then creates (or updates when [SaveOfferParams.id] is set).
class SaveOffer extends UseCase<Offer, SaveOfferParams> {
  const SaveOffer(this._repo);
  final OffersRepository _repo;

  @override
  Future<Result<Offer>> call(SaveOfferParams params) async {
    final problem = params.input.validate(isAdmin: params.isAdmin);
    if (problem != null) return Err(ValidationFailure(problem));
    return params.id == null ? _repo.create(params.input) : _repo.update(params.id!, params.input);
  }
}

class DeleteOffer extends UseCase<void, int> {
  const DeleteOffer(this._repo);
  final OffersRepository _repo;
  @override
  Future<Result<void>> call(int params) => _repo.delete(params);
}
