import 'package:skardu_travel/core/error/exceptions.dart';
import 'package:skardu_travel/core/storage/local_storage.dart';
import 'package:skardu_travel/core/utils/json.dart';
import 'package:skardu_travel/core/utils/result.dart';

import '../../domain/entities/tour.dart';
import '../../domain/repositories/tours_repository.dart';
import '../datasources/tours_remote_data_source.dart';
import '../models/tour_model.dart';

class ToursRepositoryImpl implements ToursRepository {
  ToursRepositoryImpl(this._remote, this._storage);
  final ToursRemoteDataSource _remote;
  final LocalStorage _storage;

  @override
  Future<Result<List<Tour>>> tours({String? q, String? kind, int? trekId}) => guard(() async {
        try {
          return await _remote.tours(q: q, kind: kind, trekId: trekId);
        } on NetworkException {
          final list = asMapList(_storage.syncData['tours']).map(TourModel.fromJson).where((t) {
            if (trekId != null && t.trekId != trekId) return false;
            if (q != null && q.isNotEmpty && !t.title.toLowerCase().contains(q.toLowerCase())) return false;
            return true;
          }).toList();
          if (list.isEmpty) rethrow;
          return list;
        }
      });

  @override
  Future<Result<Tour>> tour(int id) => guard(() => _remote.tour(id));

  @override
  Future<Result<List<Trek>>> treks({int? regionId, String? difficulty, String? q}) => guard(() async {
        try {
          return await _remote.treks(regionId: regionId, difficulty: difficulty, q: q);
        } on NetworkException {
          final list = asMapList(_storage.syncData['treks']).map(TrekModel.fromJson).toList();
          if (list.isEmpty) rethrow;
          return list;
        }
      });

  @override
  Future<Result<Trek>> trek(int id) => guard(() => _remote.trek(id));

  @override
  Future<Result<List<Tour>>> myTours() => guard(_remote.myTours);

  @override
  Future<Result<Tour>> createTour(Map<String, dynamic> body) => guard(() => _remote.createTour(body));

  @override
  Future<Result<Tour>> updateTour(int id, Map<String, dynamic> body) => guard(() => _remote.updateTour(id, body));
}
