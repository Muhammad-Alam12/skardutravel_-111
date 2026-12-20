import 'package:get/get.dart';

import '../../domain/repositories/hotels_repository.dart';
import '../../domain/usecases/hotel_usecases.dart';
import '../controllers/hotel_detail_controller.dart';
import '../controllers/hotel_list_controller.dart';

class HotelListBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => HotelListController(GetHotels(Get.find<HotelsRepository>())));
  }
}

class HotelDetailBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => HotelDetailController(GetHotelDetail(Get.find<HotelsRepository>())));
  }
}
