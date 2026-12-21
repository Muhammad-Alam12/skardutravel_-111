import 'dart:io';

import 'package:skardu_travel/core/utils/result.dart';
import 'package:skardu_travel/features/places/domain/entities/place.dart';

import '../../domain/entities/new_place.dart';
import '../../domain/repositories/my_places_repository.dart';
import '../datasources/my_places_remote_data_source.dart';

class MyPlacesRepositoryImpl implements MyPlacesRepository {
  MyPlacesRepositoryImpl(this._remote);
  final MyPlacesRemoteDataSource _remote;

  @override
  Future<Result<Place>> submit(NewPlace place) => guard(() => _remote.submit(place.toJson()));

  @override
  Future<Result<List<Place>>> mine() => guard(_remote.mine);

  @override
  Future<Result<Place>> update(int id, NewPlace place) => guard(() => _remote.update(id, place.toJson()));

  @override
  Future<Result<void>> delete(int id) => guard(() => _remote.delete(id));

  @override
  Future<Result<NearbyEverything>> nearbyEverything(double lat, double lng, {double radiusKm = 25}) =>
      guard(() => _remote.nearbyEverything(lat, lng, radiusKm));

  @override
  Future<Result<String>> uploadPhoto(File file) => guard(() => _remote.upload(file));
}
