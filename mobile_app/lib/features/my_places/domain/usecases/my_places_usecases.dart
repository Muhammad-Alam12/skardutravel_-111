import 'package:skardu_travel/core/error/failures.dart';
import 'package:skardu_travel/core/usecase/usecase.dart';
import 'package:skardu_travel/core/utils/result.dart';
import 'package:skardu_travel/features/places/domain/entities/place.dart';

import '../entities/new_place.dart';
import '../repositories/my_places_repository.dart';

/// Validates locally, then submits a new place (or edits one when [id] is set).
class SavePlaceParams {
  final NewPlace place;
  final int? id;
  const SavePlaceParams(this.place, {this.id});
}

class SubmitPlace extends UseCase<Place, SavePlaceParams> {
  const SubmitPlace(this._repo);
  final MyPlacesRepository _repo;

  @override
  Future<Result<Place>> call(SavePlaceParams params) async {
    final problem = params.place.validate();
    if (problem != null) return Err(ValidationFailure(problem));
    return params.id == null ? _repo.submit(params.place) : _repo.update(params.id!, params.place);
  }
}

class GetMyPlaces extends UseCase<List<Place>, NoParams> {
  const GetMyPlaces(this._repo);
  final MyPlacesRepository _repo;
  @override
  Future<Result<List<Place>>> call(NoParams params) => _repo.mine();
}

class DeleteMyPlace extends UseCase<void, int> {
  const DeleteMyPlace(this._repo);
  final MyPlacesRepository _repo;
  @override
  Future<Result<void>> call(int params) => _repo.delete(params);
}
