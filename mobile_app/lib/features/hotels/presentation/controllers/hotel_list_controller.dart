import 'package:get/get.dart';

import '../../domain/entities/hotel.dart';
import '../../domain/repositories/hotels_repository.dart';
import '../../domain/usecases/hotel_usecases.dart';

class HotelListController extends GetxController {
  HotelListController(this._getHotels);
  final GetHotels _getHotels;

  final hotels = <Hotel>[].obs;
  final loading = false.obs;
  final error = RxnString();
  final filter = const HotelFilter().obs;

  static const amenities = ['wifi', 'parking', 'heating', 'hot_water', 'restaurant', 'generator', 'lake_view'];

  @override
  void onInit() {
    super.onInit();
    final arg = Get.arguments;
    if (arg is String && arg.isNotEmpty) filter.value = HotelFilter(q: arg);
    load();
  }

  Future<void> load() async {
    loading.value = true;
    error.value = null;
    final r = await _getHotels(filter.value);
    loading.value = false;
    r.fold((f) => error.value = f.message, hotels.assignAll);
  }

  void apply(HotelFilter f) {
    filter.value = f;
    load();
  }

  void search(String q) => apply(filter.value.copyWith(q: q));
}
