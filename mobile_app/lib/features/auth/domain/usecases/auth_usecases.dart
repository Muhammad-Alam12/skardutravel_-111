import 'package:skardu_travel/core/usecase/usecase.dart';
import 'package:skardu_travel/core/utils/result.dart';

import '../entities/user.dart';
import '../repositories/auth_repository.dart';

class LoginParams {
  final String login;
  final String password;
  const LoginParams(this.login, this.password);
}

class Login extends UseCase<User, LoginParams> {
  const Login(this._repo);
  final AuthRepository _repo;

  @override
  Future<Result<User>> call(LoginParams params) => _repo.login(params.login, params.password);
}

class Register extends UseCase<User, RegisterParams> {
  const Register(this._repo);
  final AuthRepository _repo;

  @override
  Future<Result<User>> call(RegisterParams params) => _repo.register(params);
}

class GetMe extends UseCase<User, NoParams> {
  const GetMe(this._repo);
  final AuthRepository _repo;

  @override
  Future<Result<User>> call(NoParams params) => _repo.me();
}

class UpdateProfile extends UseCase<User, Map<String, dynamic>> {
  const UpdateProfile(this._repo);
  final AuthRepository _repo;

  @override
  Future<Result<User>> call(Map<String, dynamic> params) {
    final cleaned = Map<String, dynamic>.from(params)
      ..removeWhere((k, v) => v == null || (v is String && v.trim().isEmpty));
    return _repo.updateProfile(cleaned);
  }
}

class Logout extends UseCase<void, NoParams> {
  const Logout(this._repo);
  final AuthRepository _repo;

  @override
  Future<Result<void>> call(NoParams params) => guard(_repo.logout);
}
