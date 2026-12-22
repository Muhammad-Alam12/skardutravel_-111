import 'package:get/get.dart';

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
