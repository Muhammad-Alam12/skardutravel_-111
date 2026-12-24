import 'dart:io';

import 'package:skardu_travel/core/error/exceptions.dart';
import 'package:skardu_travel/core/network/api_client.dart';
import 'package:skardu_travel/core/storage/local_storage.dart';
import 'package:skardu_travel/core/utils/json.dart';
import 'package:skardu_travel/core/utils/result.dart';
import 'package:skardu_travel/core/weather/direct_weather.dart';

import '../../domain/entities/extras_entities.dart';
import '../../domain/repositories/extras_repository.dart';
import '../datasources/extras_remote_data_source.dart';
import '../models/extras_models.dart';

class ExtrasRepositoryImpl implements ExtrasRepository {
  ExtrasRepositoryImpl(this._remote, this._api, this._storage, {DirectWeather? direct}) : _direct = direct;
  final ExtrasRemoteDataSource _remote;
  final DirectWeather? _direct;
  final ApiClient _api;
  final LocalStorage _storage;

  static const _kEmergency = 'cache_emergency';
  static const _kGuides = 'cache_guides';
  static const _kPhrases = 'cache_phrasebook';
  static const _kPackingPrefix = 'cache_packing_';
  static const _kChecksPrefix = 'packing_checks_';

  /// Runs [online]; on network failure returns cached JSON from [key] mapped by [fromCache].
  Future<T> _cached<T>(String key, Future<dynamic> Function() online, T Function(dynamic json, bool cached) map) async {
    try {
      final json = await online();
      await _storage.write(key, json);
      return map(json, false);
    } on NetworkException {
      final c = _storage.read(key);
      if (c == null) rethrow;
      return map(c, true);
    }
  }

  @override
  /// Open-Meteo straight from the phone first (own IP, own quota), then our API (which falls back to
  /// MET Norway), then the last good copy saved on the phone. Never throws a raw server error at the UI.
  Future<Result<Weather>> weather(double lat, double lng) => guard(() async {
        final key = 'cache_weather_${lat.toStringAsFixed(1)}_${lng.toStringAsFixed(1)}';
        Map<String, dynamic>? fresh;
        final direct = _direct;
        if (direct != null) {
          try {
            fresh = await direct.weather(lat, lng);
          } catch (_) {
            fresh = null;
          }
        }
        if (fresh == null) {
          try {
            final j = asMap(await _remote.weather(lat, lng));
            if (j['available'] != false && j['current'] is Map) fresh = j;
          } catch (_) {
            fresh = null;
          }
        }
        if (fresh != null) {
          try {
            await _storage.write(key, fresh);
          } catch (_) {}
          return ExtrasMapper.weather(fresh);
        }
        final saved = _storage.read(key);
        if (saved is Map) return ExtrasMapper.weather(asMap(saved), stale: true);
        throw const ServerException(weatherUnavailableMessage);
      });

  static const weatherUnavailableMessage = 'Weather unavailable, tap to retry';

  @override
  Future<Result<EmergencyInfo>> emergency(double? lat, double? lng) => guard(() async {
        try {
          return await _cached(_kEmergency, () => _remote.emergency(lat, lng),
              (j, cached) => ExtrasMapper.emergency(asMap(j), fromCache: cached));
        } on NetworkException {
          return EmergencyInfo.fallback;
        }
      });

  @override
  Future<Result<ShareLink>> createShare({int? bookingId, int hours = 6}) => guard(() async {
        final j = await _remote.createShare(bookingId, hours);
        return ShareLink(asString(j['token']), asString(j['url']));
      });

  @override
  Future<Result<void>> pushShareLocation(String token, double lat, double lng) =>
      guard(() => _remote.pushShareLocation(token, lat, lng));

  @override
  Future<Result<List<InfoGuide>>> guides() =>
      guard(() => _cached(_kGuides, _remote.guides, (j, _) => asMapList(j).map(ExtrasMapper.guide).toList()));

  @override
  Future<Result<InfoGuide>> guide(String slug) => guard(() async {
        try {
          return ExtrasMapper.guide(await _remote.guide(slug));
        } on NetworkException {
          final list = asMapList(_storage.read(_kGuides)).map(ExtrasMapper.guide);
          return list.firstWhere((g) => g.slug == slug, orElse: () => throw const NetworkException());
        }
      });

  @override
  Future<Result<BudgetEstimate>> budget(BudgetInput input) =>
      guard(() async => ExtrasMapper.budget(await _remote.budget(input.toJson())));

  @override
  Future<Result<List<PackingItem>>> packing(String season, String activity) => guard(() => _cached(
        '$_kPackingPrefix${season}_$activity',
        () => _remote.packing(season, activity),
        (j, _) => asMapList(asMap(j)['items']).map(ExtrasMapper.packingItem).toList(),
      ));

  @override
  Map<String, bool> packingChecks(String listKey) {
    final m = asMap(_storage.read('$_kChecksPrefix$listKey'));
    return m.map((k, v) => MapEntry(k, asBool(v)));
  }

  @override
  Future<void> savePackingChecks(String listKey, Map<String, bool> checks) =>
      _storage.write('$_kChecksPrefix$listKey', checks);

  @override
  Future<Result<FuelInfo>> fuelAlongRoute(double fromLat, double fromLng, double toLat, double toLng) =>
      guard(() async => ExtrasMapper.fuel(await _remote.fuel(fromLat, fromLng, toLat, toLng)));

  @override
  Future<Result<List<TravelerPost>>> posts(int placeId) =>
      guard(() async => (await _remote.posts(placeId)).map(ExtrasMapper.post).toList());

  @override
  Future<Result<void>> addPost(int placeId, {required String body, required String kind, File? photo}) => guard(() async {
        final photos = <String>[];
        if (photo != null) photos.add(await _api.upload(photo));
        await _remote.addPost(placeId, {'body': body, 'kind': kind, 'photos': photos});
      });

  @override
  Future<Result<List<TravelEvent>>> events({int? month}) =>
      guard(() async => (await _remote.events(month)).map(ExtrasMapper.event).toList());

  @override
  Future<Result<List<Phrase>>> phrasebook() =>
      guard(() => _cached(_kPhrases, _remote.phrasebook, (j, _) => asMapList(j).map(ExtrasMapper.phrase).toList()));

  @override
  Future<Result<Referral>> referral() => guard(() async => ExtrasMapper.referral(await _remote.referral()));

  @override
  Future<Result<List<LostFoundItem>>> lostFound() =>
      guard(() async => (await _remote.lostFound()).map(ExtrasMapper.lostFound).toList());

  @override
  Future<Result<void>> addLostFound(Map<String, dynamic> body, {File? photo}) => guard(() async {
        final data = Map<String, dynamic>.from(body);
        if (photo != null) data['photos'] = [await _api.upload(photo)];
        data.putIfAbsent('photos', () => <String>[]);
        await _remote.addLostFound(data);
      });

  @override
  Future<Result<void>> resolveLostFound(int id) => guard(() => _remote.resolveLostFound(id));

  @override
  Future<Result<void>> sos(double lat, double lng, {String? message}) => guard(() => _remote.sos(lat, lng, message));
}
