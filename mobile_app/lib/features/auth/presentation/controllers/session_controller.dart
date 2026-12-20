import 'package:get/get.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/network/realtime_service.dart';
import 'package:skardu_travel/core/offline/offline_queue.dart';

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

  Future<void> logout() async {
    await _repo.logout();
    user.value = null;
    if (Get.isRegistered<RealtimeService>()) Get.find<RealtimeService>().disconnect();
    Get.offAllNamed(Routes.login);
  }

  /// Token expired / revoked (401 from the API).
  void onUnauthorized() {
    if (user.value == null) return;
    logout();
  }
}
