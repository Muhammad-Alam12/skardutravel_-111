import 'package:get/get.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/network/api_client.dart';
import 'package:skardu_travel/core/network/realtime_service.dart';
import 'package:skardu_travel/core/offline/offline_queue.dart';
import 'package:skardu_travel/core/widgets/snack.dart';

import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';

/// App-wide session: who is logged in and which role they have.
class SessionController extends GetxService {
  SessionController(this._repo);

  final AuthRepository _repo;
  final user = Rxn<User>();

  bool get isLoggedIn => user.value != null;
  String get role => user.value?.role ?? 'user';

  /// Called after login/register/splash.
  void start(User u) {
    user.value = u;
    if (Get.isRegistered<RealtimeService>()) Get.find<RealtimeService>().connect();
    if (Get.isRegistered<OfflineQueueService>()) Get.find<OfflineQueueService>().flush();
  }

  void updateUser(User u) => user.value = u;

  Future<void> refreshMe() async {
    final r = await _repo.me();
    r.fold((_) {}, (u) => user.value = u);
  }

  /// Where sign-out lands. The admin app points this at its own login screen.
  String loginRoute = Routes.login;

  /// Where a signed-in user starts (the admin app uses its dashboard).
  String homeRoute = Routes.shell;

  /// Which accounts may use this app (the admin app only lets admin / support in).
  bool Function(User user) canUse = (_) => true;

  /// Shown when [canUse] turns an account away.
  String deniedMessage = 'This account cannot use this app';

  bool _loggingOut = false;

  /// Cached answers belong to the account that fetched them.
  Future<void> _clearCache() async {
    if (Get.isRegistered<ApiClient>()) await Get.find<ApiClient>().cache.clear();
  }

  /// Drops the stored token / user without navigating (used when a role is turned away at login).
  Future<void> forget() async {
    await _clearCache();
    await _repo.logout();
    user.value = null;
  }

  Future<void> logout({String? message}) async {
    if (_loggingOut) return;
    _loggingOut = true;
    try {
      await _clearCache();
      await _repo.logout();
      user.value = null;
      if (Get.isRegistered<RealtimeService>()) Get.find<RealtimeService>().disconnect();
      if (Get.isRegistered<OfflineQueueService>()) Get.find<OfflineQueueService>().reset();
      Get.offAllNamed(loginRoute);
      if (message != null) Snack.info(message);
    } finally {
      _loggingOut = false;
    }
  }

  /// Token expired / revoked (401 from the API): back to the login screen once, with a note.
  void onUnauthorized() {
    if (user.value == null || _loggingOut) return;
    logout(message: 'Your session has expired. Please log in again.');
  }
}
