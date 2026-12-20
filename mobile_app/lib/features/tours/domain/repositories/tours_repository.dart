import 'package:skardu_travel/core/utils/result.dart';

import '../entities/tour.dart';

abstract class ToursRepository {
  Future<Result<List<Tour>>> tours({String? q, String? kind, int? trekId});
  Future<Result<Tour>> tour(int id);
  Future<Result<List<Trek>>> treks({int? regionId, String? difficulty, String? q});
  Future<Result<Trek>> trek(int id);
  Future<Result<List<Tour>>> myTours();
  Future<Result<Tour>> createTour(Map<String, dynamic> body);
  Future<Result<Tour>> updateTour(int id, Map<String, dynamic> body);
}
