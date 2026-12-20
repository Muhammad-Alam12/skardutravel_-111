import 'package:skardu_travel/core/utils/result.dart';

import '../entities/user.dart';

class RegisterParams {
  final String fullName;
  final String? email;
  final String? phone;
  final String password;
  final String role;
  final String? referralCode;

  const RegisterParams({
    required this.fullName,
    required this.password,
    required this.role,
    this.email,
    this.phone,
    this.referralCode,
  });

  Map<String, dynamic> toJson() => {
        'full_name': fullName,
        if (email != null && email!.isNotEmpty) 'email': email,
        if (phone != null && phone!.isNotEmpty) 'phone': phone,
        'password': password,
        'role': role,
        if (referralCode != null && referralCode!.trim().isNotEmpty) 'referral_code': referralCode!.trim(),
      };
}

abstract class AuthRepository {
  Future<Result<User>> login(String login, String password);
  Future<Result<User>> register(RegisterParams params);
  Future<Result<User>> me();
  Future<Result<User>> updateProfile(Map<String, dynamic> fields);
  User? cachedUser();
  bool get hasToken;
  Future<void> logout();
}
