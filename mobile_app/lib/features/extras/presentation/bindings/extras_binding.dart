import 'package:get/get.dart';
import 'package:skardu_travel/features/map/domain/repositories/map_repository.dart';
import 'package:skardu_travel/features/map/domain/usecases/map_usecases.dart';

import '../../domain/repositories/extras_repository.dart';
import '../../domain/usecases/extras_usecases.dart';
import '../controllers/info_controllers.dart';
import '../controllers/planning_controllers.dart';
import '../controllers/safety_controllers.dart';

ExtrasRepository get _repo => Get.find<ExtrasRepository>();

class WeatherBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(() => WeatherController(GetWeather(_repo)));
}

class EmergencyBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => EmergencyController(GetEmergencyInfo(_repo), SendSos(_repo)));
    // the "Share live trip" switch on the SOS page
    Get.lazyPut(() => TripShareController(CreateTripShare(_repo), _repo), tag: EmergencyController.shareTag);
  }
}

class TripShareBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(() => TripShareController(CreateTripShare(_repo), _repo));
}

class GuidesBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(() => GuidesController(GetGuides(_repo)));
}

class GuideDetailBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(() => GuideDetailController(GetGuide(_repo)));
}

class BudgetBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(() => BudgetController(EstimateBudget(_repo)));
}

class PackingBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(() => PackingController(GetPackingList(_repo), _repo));
}

class FuelStopsBinding extends Bindings {
  @override
  void dependencies() =>
      Get.lazyPut(() => FuelStopsController(Geocode(Get.find<MapRepository>()), GetFuelStops(_repo)));
}

class EventsBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(() => EventsController(GetEvents(_repo)));
}

class PhrasebookBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(() => PhrasebookController(GetPhrasebook(_repo)));
}

class LostFoundBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(() => LostFoundController(GetLostFound(_repo), _repo));
}
