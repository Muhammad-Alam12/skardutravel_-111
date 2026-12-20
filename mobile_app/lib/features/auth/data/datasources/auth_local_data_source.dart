import 'package:skardu_travel/core/storage/local_storage.dart';

import '../models/user_model.dart';

abstract class AuthLocalDataSource {
  String? get token;
  Future<void> saveSession(String token, UserModel user);
  Future<void> saveUser(UserModel user);
  UserModel? cachedUser();
  Future<void> clear();
}

class AuthLocalDataSourceImpl implements AuthLocalDataSource {
  AuthLocalDataSourceImpl(this._storage);
  final LocalStorage _storage;

  @override
  String? get token => _storage.token;

  @override
  Future<void> saveSession(String token, UserModel user) async {
    await _storage.saveToken(token);
    await _storage.saveUserJson(user.toJson());
  }

  @override
  Future<void> saveUser(UserModel user) => _storage.saveUserJson(user.toJson());

  @override
  UserModel? cachedUser() {
    final j = _storage.userJson;
    return j == null ? null : UserModel.fromJson(j);
  }

  @override
  Future<void> clear() => _storage.clearAuth();
}
