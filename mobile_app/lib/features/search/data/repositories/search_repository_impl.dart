import 'package:skardu_travel/core/error/exceptions.dart';
import 'package:skardu_travel/core/storage/local_storage.dart';
import 'package:skardu_travel/core/utils/json.dart';
import 'package:skardu_travel/core/utils/result.dart';
import 'package:skardu_travel/features/hotels/data/models/hotel_model.dart';
import 'package:skardu_travel/features/map/data/datasources/sync_local_data_source.dart';
import 'package:skardu_travel/features/places/data/models/place_model.dart';
import 'package:skardu_travel/features/rides/data/models/ride_models.dart';
import 'package:skardu_travel/features/tours/data/models/tour_model.dart';

import '../../domain/entities/search_results.dart';
import '../../domain/repositories/search_repository.dart';
import '../datasources/search_remote_data_source.dart';

class SearchRepositoryImpl implements SearchRepository {
  SearchRepositoryImpl(this._remote, this._sync, this._storage);
  final SearchRemoteDataSource _remote;
  final SyncLocalDataSource _sync;
  final LocalStorage _storage;

  static SearchResults parse(Map<String, dynamic> j, {bool offline = false}) => SearchResults(
        hotels: asMapList(j['hotels']).map(HotelModel.fromJson).toList(),
        places: asMapList(j['places']).map(PlaceModel.fromJson).toList(),
        treks: asMapList(j['treks']).map(TrekModel.fromJson).toList(),
        tours: asMapList(j['tours']).map(TourModel.fromJson).toList(),
        routes: asMapList(j['routes']).map(FixedRouteModel.fromJson).toList(),
        offline: offline,
      );

  /// Searches the offline copy downloaded via /api/sync.
  static SearchResults searchOffline(Map<String, dynamic> data, String q, {int limit = 20}) {
    final query = q.trim().toLowerCase();
    bool hit(Map<String, dynamic> m, List<String> keys) =>
        keys.any((k) => asString(m[k]).toLowerCase().contains(query));
    List<Map<String, dynamic>> pick(String collection, List<String> keys) =>
        asMapList(data[collection]).where((m) => hit(m, keys)).take(limit).toList();
    return parse({
      'hotels': pick('hotels', ['name', 'city', 'address']),
      'places': pick('places', ['name', 'name_ur', 'category']),
      'treks': pick('treks', ['name']),
      'tours': pick('tours', ['title', 'description']),
    }, offline: true);
  }

  @override
  Future<Result<SearchResults>> search(String q, {double? lat, double? lng}) => guard(() async {
        final query = q.trim();
        await _storage.addRecentSearch(query);
        try {
          return parse(await _remote.search(query, lat: lat, lng: lng));
        } on NetworkException {
          return searchOffline(_sync.data, query);
        }
      });

  @override
  Future<Result<List<String>>> trending() => guard(() async {
        try {
          final list = await _remote.trending();
          await _storage.write('cache_trending', list);
          return list;
        } on NetworkException {
          return asStringList(_storage.read('cache_trending'));
        }
      });

  @override
  List<String> recent() => _storage.recentSearches;

  @override
  Future<void> clearRecent() => _storage.clearRecentSearches();
}
