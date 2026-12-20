import 'package:skardu_travel/core/network/api_client.dart';
import 'package:skardu_travel/core/utils/json.dart';

import '../models/user_model.dart';

class AuthResponse {
  final String accessToken;
  final UserModel user;
  const AuthResponse(this.accessToken, this.user);

  factory AuthResponse.fromJson(Map<String, dynamic> j) =>
      AuthResponse(asString(j['access_token']), UserModel.fromJson(asMap(j['user'])));
}

abstract class AuthRemoteDataSource {
  Future<AuthResponse> login(String login, String password);
  Future<AuthResponse> register(Map<String, dynamic> body);
  Future<UserModel> me();
  Future<UserModel> updateMe(Map<String, dynamic> body);
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  AuthRemoteDataSourceImpl(this._api);
  final ApiClient _api;

  @override
  Future<AuthResponse> login(String login, String password) async =>
      AuthResponse.fromJson(asMap(await _api.post('/auth/login', body: {'login': login, 'password': password})));

  @override
  Future<AuthResponse> register(Map<String, dynamic> body) async =>
      AuthResponse.fromJson(asMap(await _api.post('/auth/register', body: body)));

  @override
  Future<UserModel> me() async => UserModel.fromJson(asMap(await _api.get('/auth/me')));

  @override
  Future<UserModel> updateMe(Map<String, dynamic> body) async =>
      UserModel.fromJson(asMap(await _api.patch('/auth/me', body: body)));
}
