import 'package:skardu_travel/core/error/exceptions.dart';
import 'package:skardu_travel/core/utils/json.dart';
import 'package:skardu_travel/core/utils/result.dart';

import '../../domain/entities/map_entities.dart';
import '../../domain/repositories/map_repository.dart';
import '../datasources/map_remote_data_source.dart';
import '../datasources/sync_local_data_source.dart';
import '../models/map_models.dart';

class MapRepositoryImpl implements MapRepository {
  MapRepositoryImpl(this._remote, this._local);
  final MapRemoteDataSource _remote;
  final SyncLocalDataSource _local;

  @override
  Future<Result<List<Region>>> regions() => guard(() async {
        try {
          return await _remote.regions();
        } on NetworkException {
          final cached = asMapList(_local.data['regions']).map(RegionModel.fromJson).toList();
          if (cached.isEmpty) rethrow;
          return cached;
        }
      });

  @override
  Future<Result<SyncSummary>> sync({int? regionId, bool full = false}) => guard(() async {
        final delta = await _remote.sync(since: full ? null : _local.lastSync, regionId: regionId);
        final merged = await _local.apply(delta);
        int n(String k) => asMapList(merged[k]).length;
        return SyncSummary(
          serverTime: asString(delta['server_time']),
          places: n('places'),
          hotels: n('hotels'),
          treks: n('treks'),
          tours: n('tours'),
          roads: n('roads'),
        );
      });

  @override
  Future<Result<RouteResult>> route(double fromLat, double fromLng, double toLat, double toLng) =>
      guard(() => _remote.route(fromLat, fromLng, toLat, toLng));

  /// Online geocoder, with offline fallback to names in the synced places.
  @override
  Future<Result<List<GeoPoint>>> geocode(String q) => guard(() async {
        try {
          return await _remote.geocode(q);
        } on NetworkException {
          final query = q.toLowerCase();
          return asMapList(_local.data['places'])
              .where((p) => asString(p['name']).toLowerCase().contains(query))
              .take(10)
              .map((p) => GeoPoint(name: asString(p['name']), lat: asDouble(p['lat']), lng: asDouble(p['lng'])))
              .toList();
        }
      });
}
