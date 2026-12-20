import 'package:skardu_travel/core/usecase/usecase.dart';
import 'package:skardu_travel/core/utils/result.dart';

import '../../data/datasources/places_remote_data_source.dart';
import '../entities/place.dart';
import '../repositories/places_repository.dart';

class GetPlaces extends UseCase<List<Place>, PlaceQuery> {
  const GetPlaces(this._repo);
  final PlacesRepository _repo;
  @override
  Future<Result<List<Place>>> call(PlaceQuery params) => _repo.getPlaces(params);
}

class GetPlace extends UseCase<Place, int> {
  const GetPlace(this._repo);
  final PlacesRepository _repo;
  @override
  Future<Result<Place>> call(int params) => _repo.getPlace(params);
}

class GetPlaceCategories extends UseCase<List<String>, NoParams> {
  const GetPlaceCategories(this._repo);
  final PlacesRepository _repo;
  @override
  Future<Result<List<String>>> call(NoParams params) => _repo.categories();
}

class GetPlaceSeason extends UseCase<PlaceSeason, int> {
  const GetPlaceSeason(this._repo);
  final PlacesRepository _repo;
  @override
  Future<Result<PlaceSeason>> call(int params) => _repo.season(params);
}
