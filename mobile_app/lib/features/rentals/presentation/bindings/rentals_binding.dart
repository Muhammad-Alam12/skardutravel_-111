import 'package:get/get.dart';

import '../../domain/repositories/rentals_repository.dart';
import '../../domain/usecases/rental_usecases.dart';
import '../controllers/rental_detail_controller.dart';
import '../controllers/rentals_controller.dart';

class RentalsBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(() => RentalsController(GetRentals(Get.find<RentalsRepository>())));
}

class RentalDetailBinding extends Bindings {
  @override
  void dependencies() {
    final arg = Get.arguments;
    Get.lazyPut(() => RentalDetailController(GetRentalDetail(Get.find<RentalsRepository>()), argument: arg));
  }
}
