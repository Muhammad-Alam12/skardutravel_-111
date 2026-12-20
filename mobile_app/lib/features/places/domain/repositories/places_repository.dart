import 'package:skardu_travel/core/utils/result.dart';

import '../../data/datasources/places_remote_data_source.dart';
import '../entities/place.dart';

abstract class PlacesRepository {
  Future<Result<List<Place>>> getPlaces(PlaceQuery query);
  Future<Result<Place>> getPlace(int id);
  Future<Result<List<String>>> categories();
  Future<Result<PlaceSeason>> season(int id);
}
