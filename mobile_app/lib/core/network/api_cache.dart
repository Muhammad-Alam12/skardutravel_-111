import 'dart:async';

import '../storage/local_storage.dart';

/// Response cache for GET requests: makes screens open instantly and hides the free server's
/// slow wake-up.
///
/// * fresh (younger than [ttl]): the cached answer is returned without touching the network;
/// * stale: the network is asked, but if it has not answered within [patience] the cached copy is
///   shown and the request finishes in the background, refreshing the cache for next time;
/// * offline / server error: the cached copy is shown when there is one.
///
/// Any write (POST/PATCH/DELETE) marks everything stale, so the next read goes to the server.
/// Pull-to-refresh skips the fresh copy via [ApiCache.forceNetwork].
/// The most useful lists are also kept on disk ([persistPrefixes]) so a cold start has data.
class ApiCache {
  ApiCache({
    this.storage,
    this.ttl = const Duration(seconds: 45),
    this.patience = const Duration(seconds: 4),
    this.maxEntries = 300,
    this.maxPersisted = 40,
  });

  final LocalStorage? storage;
  final Duration ttl;
  final Duration patience;
  final int maxEntries;
  final int maxPersisted;

  static const _indexKey = 'api_cache_index';
  static const _prefix = 'api_cache:';
  static const _zoneKey = #apiCacheForceNetwork;

  /// Paths that change every few seconds or are personal one-offs: never served from cache.
  static const noCachePrefixes = [
    '/auth/', '/chat/', '/chats', '/rides/requests/', '/driver/nearby', '/promo/', '/share/', '/rooms/',
  ];

  /// Paths whose last answer survives an app restart (opened from Home / tabs).
  static const persistPrefixes = [
    '/hotels', '/places', '/tours', '/treks', '/roads', '/offers', '/rentals', '/rides/routes', '/regions',
    '/bookings/mine', '/notifications', '/events', '/guides', '/search/trending', '/trips', '/partner/earnings',
    '/admin/dashboard',
  ];

  final _mem = <String, _Entry>{};
  DateTime _staleBefore = DateTime.fromMillisecondsSinceEpoch(0);

  /// Runs [body] so every GET inside it asks the server (used by pull-to-refresh).
  static Future<T> forceNetwork<T>(Future<T> Function() body) => runZoned(body, zoneValues: {_zoneKey: true});

  static bool get _forced => Zone.current[_zoneKey] == true;

  static String keyFor(String path, Map<String, dynamic>? query) {
    if (query == null || query.isEmpty) return path;
    final keys = query.keys.toList()..sort();
    return '$path?${keys.map((k) => '$k=${query[k]}').join('&')}';
  }

  bool cacheable(String path) => !noCachePrefixes.any(path.startsWith);
  bool _persistable(String path) => persistPrefixes.any((p) => path == p || path.startsWith('$p/'));

  _Entry? _read(String key) {
    final m = _mem[key];
    if (m != null) return m;
    final raw = storage?.read('$_prefix$key');
    if (raw is Map && raw['at'] != null) {
      final e = _Entry(raw['data'], DateTime.tryParse(raw['at'].toString()) ?? DateTime(2000));
      _mem[key] = e;
      return e;
    }
    return null;
  }

  /// Cached JSON for a GET, or null.
  dynamic peek(String path, [Map<String, dynamic>? query]) => _read(keyFor(path, query))?.data;

  bool _isFresh(_Entry e) =>
      !_forced && e.at.isAfter(_staleBefore) && DateTime.now().difference(e.at) < ttl;

  void put(String path, Map<String, dynamic>? query, dynamic data) {
    final key = keyFor(path, query);
    final e = _Entry(data, DateTime.now());
    _mem[key] = e;
    if (_mem.length > maxEntries) _mem.remove(_mem.keys.first);
    if (storage != null && _persistable(path)) _persist(key, e);
  }

  void _persist(String key, _Entry e) {
    final s = storage!;
    final index = (s.read(_indexKey) as List?)?.map((x) => x.toString()).toList() ?? <String>[];
    index
      ..remove(key)
      ..add(key);
    while (index.length > maxPersisted) {
      s.remove('$_prefix${index.removeAt(0)}');
    }
    s.write('$_prefix$key', {'at': e.at.toIso8601String(), 'data': e.data});
    s.write(_indexKey, index);
  }

  /// After a write: everything already cached is stale (still usable as a fallback).
  void invalidate() => _staleBefore = DateTime.now();

  /// Sign-out: forget everything (answers depend on who was signed in).
  Future<void> clear() async {
    _mem.clear();
    final s = storage;
    if (s == null) return;
    final index = (s.read(_indexKey) as List?)?.map((x) => x.toString()).toList() ?? const <String>[];
    for (final k in index) {
      await s.remove('$_prefix$k');
    }
    await s.remove(_indexKey);
  }

  /// Serves [path] according to the rules above. [fetch] does the real request and must throw on failure.
  Future<dynamic> get(String path, Map<String, dynamic>? query, Future<dynamic> Function() fetch) async {
    if (!cacheable(path)) return fetch();
    final key = keyFor(path, query);
    final cached = _read(key);
    if (cached != null && _isFresh(cached)) return cached.data;

    final network = fetch().then((data) {
      put(path, query, data);
      return data;
    });
    if (cached == null) return network;

    // stale copy available: race the network against our patience, fall back on failure
    final completer = Completer<dynamic>();
    final timer = Timer(patience, () {
      if (!completer.isCompleted) completer.complete(cached.data);
    });
    network.then((data) {
      timer.cancel();
      if (!completer.isCompleted) completer.complete(data);
    }, onError: (Object e, StackTrace st) {
      timer.cancel();
      if (!completer.isCompleted) {
        if (_isClientError(e)) {
          completer.completeError(e, st);
        } else {
          completer.complete(cached.data);
        }
      }
    });
    return completer.future;
  }

  /// 4xx answers (not found, forbidden, expired login...) are real answers, not outages: never hide them.
  bool Function(Object e) isClientError = (_) => false;
  bool _isClientError(Object e) => isClientError(e);
}

class _Entry {
  final dynamic data;
  final DateTime at;
  _Entry(this.data, this.at);
}
