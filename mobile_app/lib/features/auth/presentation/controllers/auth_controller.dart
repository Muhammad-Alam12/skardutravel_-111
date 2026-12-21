import 'package:get/get.dart';

import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/auth_usecases.dart';
import 'session_controller.dart';

/// Handles both the login and the register forms.
class AuthController extends GetxController {
  AuthController(this._login, this._register, this._session);

  final Login _login;
  final Register _register;
  final SessionController _session;

  final loading = false.obs;
  final error = RxnString();
  final obscure = true.obs;
  final role = 'user'.obs;

  static const roles = <String, String>{
    'user': 'Traveler',
    'host': 'Hotel host',
    'driver': 'Driver',
    'guide': 'Guide',
  };

  Future<void> login(String login, String password) async {
    loading.value = true;
    error.value = null;
    final r = await _login(LoginParams(login, password));
    loading.value = false;
    r.fold((f) => error.value = f.message, _done);
  }

  Future<void> register({
    required String fullName,
    required String emailOrPhone,
    required String password,
    String? referralCode,
  }) async {
    loading.value = true;
    error.value = null;
    final v = emailOrPhone.trim();
    final isEmail = v.contains('@');
    final r = await _register(RegisterParams(
      fullName: fullName.trim(),
      email: isEmail ? v : null,
      phone: isEmail ? null : v,
      password: password,
      role: role.value,
      referralCode: referralCode,
    ));
    loading.value = false;
    r.fold((f) => error.value = f.message, _done);
  }

  Future<void> _done(User user) async {
    if (!_session.canUse(user)) {
      // signed in fine, but this app is not for that role (e.g. a traveler in the admin app)
      await _session.forget();
      error.value = _session.deniedMessage;
      return;
    }
    _session.start(user);
    Get.offAllNamed(_session.homeRoute);
  }
}
