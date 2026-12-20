import 'package:skardu_travel/core/error/exceptions.dart';
import 'package:skardu_travel/core/storage/local_storage.dart';
import 'package:skardu_travel/core/utils/json.dart';
import 'package:skardu_travel/core/utils/result.dart';

import '../../domain/entities/road_status.dart';
import '../../domain/repositories/roads_repository.dart';
import '../datasources/roads_remote_data_source.dart';
import '../models/road_status_model.dart';

class RoadsRepositoryImpl implements RoadsRepository {
  RoadsRepositoryImpl(this._remote, this._storage);
  final RoadsRemoteDataSource _remote;
  final LocalStorage _storage;

  @override
  Future<Result<List<RoadStatus>>> getRoads() => guard(() async {
        try {
          return await _remote.getRoads();
        } on NetworkException {
          final cached = asMapList(_storage.syncData['roads']).map(RoadStatusModel.fromJson).toList();
          if (cached.isEmpty) rethrow;
          return cached;
        }
      });

  @override
  Future<Result<void>> report(RoadReport report) => guard(() => _remote.report(report.toJson()));
}
