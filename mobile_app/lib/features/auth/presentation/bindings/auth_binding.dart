import 'package:get/get.dart';

import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/auth_usecases.dart';
import '../controllers/auth_controller.dart';
import '../controllers/session_controller.dart';
import '../controllers/splash_controller.dart';

class SplashBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => SplashController(
          Get.find<AuthRepository>(),
          GetMe(Get.find<AuthRepository>()),
          Get.find<SessionController>(),
        ));
  }
}

class AuthBinding extends Bindings {
  @override
  void dependencies() {
    final repo = Get.find<AuthRepository>();
    Get.lazyPut(() => AuthController(Login(repo), Register(repo), Get.find<SessionController>()), fenix: true);
  }
}
