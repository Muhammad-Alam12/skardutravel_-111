import 'package:get_storage/get_storage.dart';

/// Thin wrapper around GetStorage so the rest of the app never touches keys directly.
class LocalStorage {
  LocalStorage([GetStorage? box]) : _box = box ?? GetStorage();

  final GetStorage _box;

  static const _kToken = 'auth_token';
  static const _kUser = 'auth_user';
  static const _kRecent = 'recent_searches';
  static const _kSync = 'sync_data';
  static const _kSyncTime = 'sync_server_time';
  static const _kQueue = 'offline_queue';
  static const _kRegions = 'downloaded_regions';
  static const _kOnboarded = 'onboarded';

  static Future<void> init() => GetStorage.init();

  // ---- auth
  String? get token => _box.read<String>(_kToken);
  Future<void> saveToken(String token) => _box.write(_kToken, token);

  Map<String, dynamic>? get userJson {
    final v = _box.read(_kUser);
    if (v is Map) return Map<String, dynamic>.from(v);
    return null;
  }

  Future<void> saveUserJson(Map<String, dynamic> json) => _box.write(_kUser, json);

  /// Keys that belong to the signed-in account and must not leak into the next one.
  static const userScopedKeys = [_kQueue, _kRecent, 'pending_checkins', 'cache_planner_trips', 'cache_trending', 'cache_my_bookings'];

  /// Signs out: removes the token, the cached user and everything tied to that account
  /// (offline queue, pending check-ins, cached planner trips, recent searches).
  Future<void> clearAuth() async {
    await _box.remove(_kToken);
    await _box.remove(_kUser);
    for (final k in userScopedKeys) {
      await _box.remove(k);
    }
  }

  // ---- recent searches
  List<String> get recentSearches =>
      (_box.read<List>(_kRecent) ?? const []).map((e) => e.toString()).toList();

  Future<void> addRecentSearch(String q) async {
    final query = q.trim();
    if (query.isEmpty) return;
    final list = recentSearches..remove(query);
    list.insert(0, query);
    await _box.write(_kRecent, list.take(10).toList());
  }

  Future<void> clearRecentSearches() => _box.remove(_kRecent);

  // ---- offline sync data (places, hotels, treks, tours, roads, regions)
  Map<String, dynamic> get syncData {
    final v = _box.read(_kSync);
    if (v is Map) return Map<String, dynamic>.from(v);
    return <String, dynamic>{};
  }

  Future<void> saveSyncData(Map<String, dynamic> data) => _box.write(_kSync, data);

  String? get lastSyncTime => _box.read<String>(_kSyncTime);
  Future<void> saveLastSyncTime(String iso) => _box.write(_kSyncTime, iso);

  // ---- offline queue
  List<Map<String, dynamic>> get offlineQueue => (_box.read<List>(_kQueue) ?? const [])
      .whereType<Map>()
      .map((e) => Map<String, dynamic>.from(e))
      .toList();

  Future<void> saveOfflineQueue(List<Map<String, dynamic>> items) => _box.write(_kQueue, items);

  // ---- downloaded map regions (ids)
  List<int> get downloadedRegions =>
      (_box.read<List>(_kRegions) ?? const []).map((e) => int.tryParse(e.toString()) ?? 0).toList();

  Future<void> markRegionDownloaded(int id) async {
    final list = downloadedRegions;
    if (!list.contains(id)) list.add(id);
    await _box.write(_kRegions, list);
  }

  Future<void> removeRegion(int id) async {
    final list = downloadedRegions..remove(id);
    await _box.write(_kRegions, list);
  }

  bool get onboarded => _box.read<bool>(_kOnboarded) ?? false;
  Future<void> setOnboarded() => _box.write(_kOnboarded, true);

  // ---- generic JSON slots (emergency cache, packing checks, planner trips, language...)
  dynamic read(String key) => _box.read(key);
  Future<void> write(String key, dynamic value) => _box.write(key, value);
  Future<void> remove(String key) => _box.remove(key);
}
