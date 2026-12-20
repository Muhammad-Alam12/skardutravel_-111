import 'package:skardu_travel/core/usecase/usecase.dart';
import 'package:skardu_travel/core/utils/result.dart';

import '../entities/map_entities.dart';
import '../repositories/map_repository.dart';

class GetRegions extends UseCase<List<Region>, NoParams> {
  const GetRegions(this._repo);
  final MapRepository _repo;
  @override
  Future<Result<List<Region>>> call(NoParams params) => _repo.regions();
}

class SyncOfflineData extends UseCase<SyncSummary, int?> {
  const SyncOfflineData(this._repo);
  final MapRepository _repo;
  @override
  Future<Result<SyncSummary>> call(int? params) => _repo.sync(regionId: params);
}

class RouteParams {
  final double fromLat, fromLng, toLat, toLng;
  const RouteParams(this.fromLat, this.fromLng, this.toLat, this.toLng);
}

class GetRoute extends UseCase<RouteResult, RouteParams> {
  const GetRoute(this._repo);
  final MapRepository _repo;
  @override
  Future<Result<RouteResult>> call(RouteParams p) => _repo.route(p.fromLat, p.fromLng, p.toLat, p.toLng);
}

class Geocode extends UseCase<List<GeoPoint>, String> {
  const Geocode(this._repo);
  final MapRepository _repo;
  @override
  Future<Result<List<GeoPoint>>> call(String params) => _repo.geocode(params);
}
