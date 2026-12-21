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

  static const pageSize = 20;
  final loadingMore = false.obs;
  final hasMore = true.obs;

  /// First page (filters changed or pull-to-refresh).
  Future<void> load() async {
    loading.value = true;
    error.value = null;
    final r = await _getHotels(filter.value.page(0, limit: pageSize));
    loading.value = false;
    r.fold((f) => error.value = f.message, (l) {
      hotels.assignAll(l);
      hasMore.value = l.length >= pageSize;
    });
  }

  /// Next page while the user scrolls (lazy loading).
  Future<void> loadMore() async {
    if (loadingMore.value || loading.value || !hasMore.value) return;
    loadingMore.value = true;
    final r = await _getHotels(filter.value.page(hotels.length, limit: pageSize));
    loadingMore.value = false;
    r.fold((_) => hasMore.value = false, (l) {
      final known = hotels.map((h) => h.id).toSet();
      hotels.addAll(l.where((h) => !known.contains(h.id)));
      hasMore.value = l.length >= pageSize;
    });
  }

  void apply(HotelFilter f) {
    filter.value = f;
    load();
  }

  void search(String q) => apply(filter.value.copyWith(q: q));
}
