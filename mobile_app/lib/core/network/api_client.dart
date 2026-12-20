import 'dart:io';

import 'package:dio/dio.dart';

import '../error/exceptions.dart';
import '../storage/local_storage.dart';

/// Backend location. Android emulator reaches the host machine at 10.0.2.2.
/// Override at build time: flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000
class ApiConfig {
  ApiConfig._();

  static const String baseUrl =
      String.fromEnvironment('API_BASE_URL', defaultValue: 'http://10.0.2.2:8000');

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
  ApiClient(LocalStorage storage, {Dio? dio, UnauthorizedCallback? onUnauthorized})
      : dio = dio ??
            Dio(BaseOptions(
              baseUrl: ApiConfig.apiUrl,
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 30),
              contentType: Headers.jsonContentType,
              responseType: ResponseType.json,
            )) {
    this.dio.interceptors.add(AuthInterceptor(storage, onUnauthorized: onUnauthorized));
  }

  final Dio dio;

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _send(() => dio.get(path, queryParameters: _clean(query)));

  Future<dynamic> post(String path, {Object? body, Map<String, dynamic>? query}) =>
      _send(() => dio.post(path, data: body, queryParameters: _clean(query)));

  Future<dynamic> patch(String path, {Object? body}) => _send(() => dio.patch(path, data: body));

  Future<dynamic> delete(String path) => _send(() => dio.delete(path));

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

  static Exception mapDioError(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionError:
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const NetworkException();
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
