import 'package:flutter_test/flutter_test.dart';
import 'package:skardu_travel/core/error/exceptions.dart';
import 'package:skardu_travel/core/network/api_cache.dart';

void main() {
  late ApiCache cache;
  var calls = 0;
  Future<dynamic> Function() answer(dynamic v, {Duration delay = Duration.zero}) => () async {
        calls++;
        await Future<void>.delayed(delay);
        return v;
      };

  setUp(() {
    calls = 0;
    cache = ApiCache(ttl: const Duration(minutes: 1), patience: const Duration(milliseconds: 50))
      ..isClientError = (e) => e is ServerException && (e.statusCode ?? 500) < 500;
  });

  test('fresh answers are served from memory', () async {
    expect(await cache.get('/hotels', null, answer([1])), [1]);
    expect(await cache.get('/hotels', null, answer([2])), [1]);
    expect(calls, 1);
  });

  test('a write makes the cache stale; pull-to-refresh forces the network', () async {
    await cache.get('/hotels', null, answer([1]));
    cache.invalidate();
    await Future<void>.delayed(const Duration(milliseconds: 2));
    expect(await cache.get('/hotels', null, answer([2])), [2]);
    expect(await ApiCache.forceNetwork(() => cache.get('/hotels', null, answer([3]))), [3]);
    expect(calls, 3);
  });

  test('slow server: stale copy shown after the patience, then refreshed in background', () async {
    await cache.get('/tours', {'q': 'k2'}, answer(['old']));
    cache.invalidate();
    await Future<void>.delayed(const Duration(milliseconds: 2));
    final r = await cache.get('/tours', {'q': 'k2'}, answer(['new'], delay: const Duration(milliseconds: 300)));
    expect(r, ['old']);
    await Future<void>.delayed(const Duration(milliseconds: 400));
    expect(cache.peek('/tours', {'q': 'k2'}), ['new']);
  });

  test('offline / 5xx falls back to the cache, 4xx does not', () async {
    await cache.get('/roads', null, answer(['ok']));
    cache.invalidate();
    await Future<void>.delayed(const Duration(milliseconds: 2));
    expect(await cache.get('/roads', null, () async => throw const NetworkException()), ['ok']);
    expect(() => cache.get('/roads', null, () async => throw const ServerException('gone', statusCode: 404)),
        throwsA(isA<ServerException>()));
  });

  test('live paths are never cached and query order does not matter', () async {
    await cache.get('/chat/1', null, answer([1]));
    await cache.get('/chat/1', null, answer([2]));
    expect(calls, 2);
    expect(ApiCache.keyFor('/hotels', {'b': 2, 'a': 1}), ApiCache.keyFor('/hotels', {'a': 1, 'b': 2}));
  });
}
