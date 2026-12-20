import 'package:get/get.dart';

import '../../domain/repositories/planner_repository.dart';
import '../../domain/usecases/planner_usecases.dart';
import '../controllers/planner_controller.dart';

class PlannerBinding extends Bindings {
  @override
  void dependencies() {
    final repo = Get.find<PlannerRepository>();
    Get.lazyPut(() => PlannerController(GetPlannedTrips(repo), CreatePlannedTrip(repo), repo));
  }
}

class PlannerDetailBinding extends Bindings {
  @override
  void dependencies() {
    final repo = Get.find<PlannerRepository>();
    Get.lazyPut(() => PlannerDetailController(repo, GetTripSplit(repo)));
  }
}
