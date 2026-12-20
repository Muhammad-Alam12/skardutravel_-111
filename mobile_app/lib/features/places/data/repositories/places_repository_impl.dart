import 'package:skardu_travel/core/error/exceptions.dart';
import 'package:skardu_travel/core/storage/local_storage.dart';
import 'package:skardu_travel/core/utils/json.dart';
import 'package:skardu_travel/core/utils/result.dart';

import '../../domain/entities/place.dart';
import '../../domain/repositories/places_repository.dart';
import '../datasources/places_remote_data_source.dart';
import '../models/place_model.dart';

/// Online first; falls back to places stored by the offline sync.
class PlacesRepositoryImpl implements PlacesRepository {
  PlacesRepositoryImpl(this._remote, this._storage);
  final PlacesRemoteDataSource _remote;
  final LocalStorage _storage;

  static const defaultCategories = [
    'viewpoint', 'lake', 'valley', 'fort', 'museum', 'hotel', 'restaurant', 'cafe',
    'local_food', 'handicraft', 'hospital', 'police', 'fuel', 'atm', 'mosque', 'camping',
  ];

  List<PlaceModel> _cached() => asMapList(_storage.syncData['places']).map(PlaceModel.fromJson).toList();

  @override
  Future<Result<List<Place>>> getPlaces(PlaceQuery query) => guard(() async {
        try {
          return await _remote.getPlaces(query);
        } on NetworkException {
          final q = query.q?.toLowerCase();
          final list = _cached().where((p) {
            if (query.category != null && p.category != query.category) return false;
            if (query.regionId != null && p.regionId != query.regionId) return false;
            if (q != null && q.isNotEmpty && !p.name.toLowerCase().contains(q)) return false;
            return true;
          }).toList();
          if (list.isEmpty) rethrow;
          return list;
        }
      });

  @override
  Future<Result<Place>> getPlace(int id) => guard(() async {
        try {
          return await _remote.getPlace(id);
        } on NetworkException {
          return _cached().firstWhere((p) => p.id == id, orElse: () => throw const CacheException());
        }
      });

  @override
  Future<Result<List<String>>> categories() => guard(() async {
        try {
          final list = await _remote.categories();
          final merged = {...list, ...defaultCategories}.toList();
          return merged;
        } on NetworkException {
          return defaultCategories;
        }
      });

  @override
  Future<Result<PlaceSeason>> season(int id) => guard(() => _remote.season(id));
}
