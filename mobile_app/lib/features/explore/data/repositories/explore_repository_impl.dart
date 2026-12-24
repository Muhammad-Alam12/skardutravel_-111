import 'package:skardu_travel/core/error/exceptions.dart';
import 'package:skardu_travel/core/storage/local_storage.dart';
import 'package:skardu_travel/core/utils/json.dart';
import 'package:skardu_travel/core/utils/result.dart';
import 'package:skardu_travel/core/weather/direct_weather.dart';

import '../../domain/entities/explore_entities.dart';
import '../../domain/repositories/explore_repository.dart';
import '../datasources/explore_remote_data_source.dart';
import '../models/explore_models.dart';

class ExploreRepositoryImpl implements ExploreRepository {
  ExploreRepositoryImpl(this._remote, this._storage, {DirectWeather? direct}) : _direct = direct;
  final ExploreRemoteDataSource _remote;
  final DirectWeather? _direct;
  final LocalStorage _storage;

  static const _kDest = 'cache_destinations';
  static const _kFxPrefix = 'cache_fx_';

  @override
  Future<Result<List<Destination>>> destinations({int? month}) => guard(() async {
        try {
          final list = await _remote.destinations(month);
          await _storage.write(_kDest, list);
          return list.map(destinationFromJson).toList();
        } on NetworkException {
          final c = asMapList(_storage.read(_kDest));
          if (c.isEmpty) rethrow;
          return c.map(destinationFromJson).toList();
        }
      });

  @override
  Future<Result<ItineraryPlan>> suggest(PlanRequest request) =>
      guard(() async => planFromJson(await _remote.suggest(planQuery(request))));

  @override
  Future<Result<int>> save(PlanRequest request, {String? title}) => guard(() async {
        final t = await _remote.save({
          'days': request.days,
          'regions': request.regions,
          'month': request.month,
          'interests': request.interests,
          'pace': request.pace,
          'people': request.people,
          'hotel_level': request.hotelLevel,
          if (request.startDate != null)
            'start_date': request.startDate!.toIso8601String().substring(0, 10),
          if (title != null) 'title': title,
        });
        return asInt(t['id']);
      });

  @override
  Future<Result<FxRates>> rates(String base) => guard(() async {
        try {
          final j = await _remote.currency(base);
          await _storage.write('$_kFxPrefix$base', j);
          return ratesFromJson(j);
        } on Exception {
          final c = asMap(_storage.read('$_kFxPrefix$base'));
          if (c.isEmpty) rethrow;
          return ratesFromJson(c, cached: true);
        }
      });

  static const _kFlights = 'cache_flight_conditions';

  @override
  /// Open-Meteo from the phone first, then our API (with its MET Norway fallback), then the saved copy.
  Future<Result<FlightConditions>> flights() => guard(() async {
        bool usable(Map<String, dynamic> j) => asMapList(j['airports']).any((a) => a['unavailable'] != true);
        Map<String, dynamic>? fresh;
        final direct = _direct;
        if (direct != null) {
          try {
            fresh = await direct.flights();
          } catch (_) {
            fresh = null;
          }
        }
        Object? apiError;
        if (fresh == null) {
          try {
            final j = await _remote.flights();
            if (usable(j)) fresh = j;
          } catch (e) {
            apiError = e;
          }
        }
        if (fresh != null) {
          await _storage.write(_kFlights, fresh);
          return flightsFromJson(fresh);
        }
        final c = asMap(_storage.read(_kFlights));
        if (c.isNotEmpty) return flightsFromJson(c);
        if (apiError is NetworkException) throw apiError;
        throw const ServerException('Weather unavailable, tap to retry');
      });

  @override
  Future<Result<AssistantReply>> ask(String message) =>
      guard(() async => assistantFromJson(await _remote.ask(message)));
}
