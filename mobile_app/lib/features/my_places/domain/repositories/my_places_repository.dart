import 'dart:io';

import 'package:skardu_travel/core/utils/result.dart';
import 'package:skardu_travel/features/places/domain/entities/place.dart';

import '../entities/new_place.dart';

abstract class MyPlacesRepository {
  /// Travelers' places wait for admin approval; admin/support places go live at once.
  Future<Result<Place>> submit(NewPlace place);
  Future<Result<List<Place>>> mine();
  /// An owner's edit sends the place back to "pending".
  Future<Result<Place>> update(int id, NewPlace place);
  Future<Result<void>> delete(int id);
  Future<Result<NearbyEverything>> nearbyEverything(double lat, double lng, {double radiusKm = 25});
  Future<Result<String>> uploadPhoto(File file);
}
