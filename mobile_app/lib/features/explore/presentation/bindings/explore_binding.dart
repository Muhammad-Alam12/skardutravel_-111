import 'package:get/get.dart';

import '../pages/offline_pack_page.dart';

import '../../domain/repositories/explore_repository.dart';
import '../../domain/usecases/explore_usecases.dart';
import '../controllers/explore_controllers.dart';

class SmartPlannerBinding extends Bindings {
  @override
  void dependencies() {
    final repo = Get.find<ExploreRepository>();
    Get.lazyPut(() => SmartPlannerController(SuggestItinerary(repo), SaveItinerary(repo)));
  }
}

class CurrencyBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(() => CurrencyController(GetFxRates(Get.find<ExploreRepository>())));
}

class FlightsBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<FlightsController>()) {
      Get.lazyPut(() => FlightsController(GetFlightConditions(Get.find<ExploreRepository>())));
    }
  }
}

class AssistantBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(() => AssistantController(AskAssistant(Get.find<ExploreRepository>())));
}

class OfflinePackBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(OfflinePackController.new);
}
