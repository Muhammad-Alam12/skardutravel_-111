import 'package:get/get.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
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

  Future<void> _decide() async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!_repo.hasToken) {
      Get.offAllNamed(Routes.login);
      return;
    }
    final cached = _repo.cachedUser();
    final result = await _getMe(const NoParams());
    result.fold(
      (failure) {
        // Offline: keep the cached session so the app works without signal.
        if (cached != null && failure is! ServerFailure) {
          _session.start(cached);
          Get.offAllNamed(Routes.shell);
        } else if (cached != null && (failure as ServerFailure).statusCode != 401) {
          _session.start(cached);
          Get.offAllNamed(Routes.shell);
        } else {
          _repo.logout();
          Get.offAllNamed(Routes.login);
        }
      },
      (user) {
        _session.start(user);
        Get.offAllNamed(Routes.shell);
      },
    );
  }
}
