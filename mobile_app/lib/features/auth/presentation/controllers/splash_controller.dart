import 'package:get/get.dart';
import 'package:skardu_travel/app/flavor.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/storage/local_storage.dart';
import '../../domain/entities/user.dart';
import 'package:skardu_travel/core/error/failures.dart';
import 'package:skardu_travel/core/usecase/usecase.dart';

import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/auth_usecases.dart';
import 'session_controller.dart';

class SplashController extends GetxController {
  SplashController(this._repo, this._getMe, this._session);

  final AuthRepository _repo;
  final GetMe _getMe;
  final SessionController _session;

  @override
  void onReady() {
    super.onReady();
    _decide();
  }

  /// Never waits for the (possibly sleeping) server when we already know who is signed in:
  /// open the app with the saved user, then check the session in the background.
  Future<void> _decide() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    if (!_repo.hasToken) {
      final firstLaunch = !AppFlavor.isAdmin && !Get.find<LocalStorage>().onboarded;
      Get.offAllNamed(firstLaunch ? Routes.onboarding : _session.loginRoute);
      return;
    }
    final cached = _repo.cachedUser();
    if (cached != null) {
      _enter(cached);
      // fresh profile later; an expired token triggers the 401 handler (back to login)
      _getMe(const NoParams()).then((r) => r.fold((_) {}, (u) {
            if (_session.isLoggedIn) _session.updateUser(u);
          }));
      return;
    }
    final result = await _getMe(const NoParams());
    result.fold(
      (failure) {
        if (failure is ServerFailure && failure.statusCode == 401) _repo.logout();
        Get.offAllNamed(_session.loginRoute);
      },
      _enter,
    );
  }

  void _enter(User user) {
    if (!_session.canUse(user)) {
      _repo.logout();
      Get.offAllNamed(_session.loginRoute);
      return;
    }
    _session.start(user);
    Get.offAllNamed(_session.homeRoute);
  }
}
