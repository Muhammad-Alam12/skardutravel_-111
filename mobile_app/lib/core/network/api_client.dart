import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../error/exceptions.dart';
import '../storage/local_storage.dart';
import 'api_cache.dart';

/// Backend location: the hosted API by default.
/// Override at build time, e.g. for a local server (Android emulator reaches the host at 10.0.2.2):
/// flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
class ApiConfig {
  ApiConfig._();

  static const String baseUrl =
      String.fromEnvironment('API_BASE_URL', defaultValue: 'https://skardu-travel-api.onrender.com');

  static String get apiUrl => '$baseUrl/api';

  static String get wsUrl {
    final uri = Uri.parse(baseUrl);
    final scheme = uri.scheme == 'https' ? 'wss' : 'ws';
    return uri.replace(scheme: scheme, path: '/ws').toString();
  }

  /// Makes `/uploads/x.jpg` style paths absolute.
  static String resolveUrl(String url) {
    if (url.isEmpty || url.startsWith('http')) return url;
    return url.startsWith('/') ? '$baseUrl$url' : '$baseUrl/$url';
  }

  /// OpenStreetMap standard tiles. Must send a real User-Agent (see README for the usage policy).
  static const String tileUrl = String.fromEnvironment('TILE_URL',
      defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png');
  static const String userAgentPackageName = 'pk.skardutravel.app';
}

typedef UnauthorizedCallback = void Function();

/// The free server sleeps when idle and needs up to a minute to wake up.
/// [ServerWaking.active] turns true while a request has been waiting longer than [threshold],
/// so the UI can say "Server is waking up, please wait…" instead of looking frozen.
class ServerWaking extends Interceptor {
  ServerWaking({this.threshold = const Duration(seconds: 5)});

  final Duration threshold;
  static final ValueNotifier<bool> active = ValueNotifier<bool>(false);
  static const message = 'Server is waking up, please wait…';
  static int _slow = 0;

  final _timers = <RequestOptions, Timer>{};

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    _timers[options] = Timer(threshold, () {
      _slow++;
      options.extra['_slow'] = true;
      active.value = true;
    });
    handler.next(options);
  }

  void _done(RequestOptions options) {
    _timers.remove(options)?.cancel();
    if (options.extra['_slow'] == true) {
      options.extra.remove('_slow');
      _slow = (_slow - 1).clamp(0, 1 << 30);
      if (_slow == 0) active.value = false;
    }
  }

  @override
  void onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) {
    _done(response.requestOptions);
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    _done(err.requestOptions);
    handler.next(err);
  }
}

/// Adds the JWT to every request and reports 401s.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._storage, {this.onUnauthorized});

  final LocalStorage _storage;
  final UnauthorizedCallback? onUnauthorized;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = _storage.token;
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final isAuthCall = err.requestOptions.path.startsWith('/auth/login') ||
        err.requestOptions.path.startsWith('/auth/register');
    if (err.response?.statusCode == 401 && !isAuthCall && _storage.token != null) {
      onUnauthorized?.call();
    }
    handler.next(err);
  }
}

/// Single HTTP entry point. Returns decoded JSON or throws [ServerException]/[NetworkException].
class ApiClient {
  ApiClient(LocalStorage storage, {Dio? dio, UnauthorizedCallback? onUnauthorized, ApiCache? cache})
      : cache = cache ?? ApiCache(storage: storage),
        dio = dio ??
            Dio(BaseOptions(
              baseUrl: ApiConfig.apiUrl,
              // generous: the free server can take ~50 s to wake up
              connectTimeout: const Duration(seconds: 60),
              receiveTimeout: const Duration(seconds: 60),
              contentType: Headers.jsonContentType,
              responseType: ResponseType.json,
            )) {
    this.dio.interceptors.add(AuthInterceptor(storage, onUnauthorized: onUnauthorized));
    this.dio.interceptors.add(ServerWaking());
    this.cache.isClientError = (e) {
      final code = e is ServerException ? e.statusCode : null;
      return code != null && code >= 400 && code < 500;
    };
  }

  final Dio dio;

  /// GET answers cache (see [ApiCache]): instant screens, slow-server fallback.
  final ApiCache cache;

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) {
    final q = _clean(query);
    return cache.get(path, q, () => _send(() => dio.get(path, queryParameters: q)));
  }

  /// Any write makes cached reads stale.
  Future<dynamic> _write(Future<dynamic> Function() call) async {
    try {
      return await call();
    } finally {
      cache.invalidate();
    }
  }

  Future<dynamic> post(String path, {Object? body, Map<String, dynamic>? query}) =>
      _write(() => _send(() => dio.post(path, data: body, queryParameters: _clean(query))));

  Future<dynamic> patch(String path, {Object? body}) => _write(() => _send(() => dio.patch(path, data: body)));

  Future<dynamic> delete(String path) => _write(() => _send(() => dio.delete(path)));

  /// POST /uploads (multipart field `file`) -> returns the stored url.
  Future<String> upload(File file) async {
    final name = file.path.split(Platform.pathSeparator).last;
    final form = FormData.fromMap({'file': await MultipartFile.fromFile(file.path, filename: name)});
    final res = await _send(() => dio.post('/uploads', data: form));
    if (res is Map && res['url'] != null) return res['url'].toString();
    throw const ServerException('Upload failed');
  }

  static Map<String, dynamic>? _clean(Map<String, dynamic>? q) {
    if (q == null) return null;
    final out = <String, dynamic>{};
    q.forEach((k, v) {
      if (v == null) return;
      if (v is String && v.isEmpty) return;
      out[k] = v;
    });
    return out;
  }

  Future<dynamic> _send(Future<Response<dynamic>> Function() call) async {
    try {
      final res = await call();
      return res.data;
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  /// Shown when the (sleeping) server took too long to answer.
  static const timeoutMessage = 'Server is waking up, please wait… then try again.';

  static Exception mapDioError(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionError:
        return const NetworkException();
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const NetworkException(timeoutMessage);
      default:
        break;
    }
    if (e.error is SocketException) return const NetworkException();
    final res = e.response;
    if (res != null) {
      return ServerException(_detail(res.data) ?? 'Request failed (${res.statusCode})',
          statusCode: res.statusCode);
    }
    return ServerException(e.message ?? 'Request failed');
  }

  /// FastAPI errors: {"detail": "..."} or {"detail": [{"msg": ...}]}
  static String? _detail(dynamic data) {
    if (data is Map && data['detail'] != null) {
      final d = data['detail'];
      if (d is String) return d;
      if (d is List && d.isNotEmpty) {
        final first = d.first;
        if (first is Map && first['msg'] != null) {
          final loc = first['loc'] is List ? (first['loc'] as List).last : null;
          return loc != null ? '$loc: ${first['msg']}' : first['msg'].toString();
        }
      }
      return d.toString();
    }
    return null;
  }
}
