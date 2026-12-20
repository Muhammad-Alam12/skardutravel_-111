import 'package:get/get.dart';
import 'package:skardu_travel/core/storage/local_storage.dart';
import 'package:skardu_travel/features/auth/domain/repositories/auth_repository.dart';
import 'package:skardu_travel/features/auth/domain/usecases/auth_usecases.dart';
import 'package:skardu_travel/features/auth/presentation/controllers/session_controller.dart';
import 'package:skardu_travel/features/extras/domain/repositories/extras_repository.dart';
import 'package:skardu_travel/features/extras/domain/usecases/extras_usecases.dart';
import 'package:skardu_travel/features/feedback/domain/repositories/feedback_repository.dart';

import '../controllers/favorites_list_controller.dart';
import '../controllers/profile_controller.dart';

class ProfileBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(
      () => ProfileController(
        Get.find<SessionController>(),
        UpdateProfile(Get.find<AuthRepository>()),
        GetReferral(Get.find<ExtrasRepository>()),
        Get.find<LocalStorage>(),
      ),
      fenix: true,
    );
  }
}

class FavoritesBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => FavoritesListController(Get.find<FeedbackRepository>()));
  }
}
