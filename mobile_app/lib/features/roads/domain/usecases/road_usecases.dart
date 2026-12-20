import 'package:skardu_travel/core/usecase/usecase.dart';
import 'package:skardu_travel/core/utils/result.dart';

import '../entities/road_status.dart';
import '../repositories/roads_repository.dart';

class GetRoads extends UseCase<List<RoadStatus>, NoParams> {
  const GetRoads(this._repo);
  final RoadsRepository _repo;
  @override
  Future<Result<List<RoadStatus>>> call(NoParams params) => _repo.getRoads();
}

class ReportRoad extends UseCase<void, RoadReport> {
  const ReportRoad(this._repo);
  final RoadsRepository _repo;
  @override
  Future<Result<void>> call(RoadReport params) => _repo.report(params);
}
