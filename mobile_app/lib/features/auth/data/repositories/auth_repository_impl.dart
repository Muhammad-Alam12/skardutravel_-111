import 'package:skardu_travel/core/utils/result.dart';

import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_data_source.dart';
import '../datasources/auth_remote_data_source.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._remote, this._local);
  final AuthRemoteDataSource _remote;
  final AuthLocalDataSource _local;

  @override
  Future<Result<User>> login(String login, String password) => guard(() async {
        final res = await _remote.login(login.trim(), password);
        await _local.saveSession(res.accessToken, res.user);
        return res.user;
      });

  @override
  Future<Result<User>> register(RegisterParams params) => guard(() async {
        final res = await _remote.register(params.toJson());
        await _local.saveSession(res.accessToken, res.user);
        return res.user;
      });

  @override
  Future<Result<User>> me() => guard(() async {
        final user = await _remote.me();
        await _local.saveUser(user);
        return user;
      });

  @override
  Future<Result<User>> updateProfile(Map<String, dynamic> fields) => guard(() async {
        final user = await _remote.updateMe(fields);
        await _local.saveUser(user);
        return user;
      });

  @override
  User? cachedUser() => _local.cachedUser();

  @override
  bool get hasToken => (_local.token ?? '').isNotEmpty;

  @override
  Future<void> logout() => _local.clear();
}
