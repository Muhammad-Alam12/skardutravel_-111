import 'package:get/get.dart';
import 'package:skardu_travel/core/usecase/usecase.dart';
import 'package:skardu_travel/core/utils/location.dart';
import 'package:skardu_travel/features/hotels/domain/entities/hotel.dart';
import 'package:skardu_travel/features/hotels/domain/repositories/hotels_repository.dart';
import 'package:skardu_travel/features/hotels/domain/usecases/hotel_usecases.dart';
import 'package:skardu_travel/features/offers/presentation/controllers/offers_store.dart';
import 'package:skardu_travel/features/places/data/datasources/places_remote_data_source.dart';
import 'package:skardu_travel/features/places/domain/entities/place.dart';
import 'package:skardu_travel/features/places/domain/usecases/place_usecases.dart';
import 'package:skardu_travel/features/roads/domain/entities/road_status.dart';
import 'package:skardu_travel/features/roads/domain/usecases/road_usecases.dart';

/// Home tab: featured hotels, road status banner and nearby places.
class HomeController extends GetxController {
  HomeController(this._hotels, this._roads, this._places);
  final GetHotels _hotels;
  final GetRoads _roads;
  final GetPlaces _places;

  final featured = <Hotel>[].obs;
  final roads = <RoadStatus>[].obs;
  final nearby = <Place>[].obs;
  final loading = false.obs;
  final error = RxnString();

  List<RoadStatus> get roadProblems => roads.where((r) => r.isProblem).toList();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    loading.value = true;
    error.value = null;
    if (Get.isRegistered<OffersStore>()) Get.find<OffersStore>().refreshIfStale(const Duration(minutes: 2));
    final hotelsF = _hotels(const HotelFilter(featuredOnly: true, sort: 'rating'));
    final roadsF = _roads(const NoParams());
    final pos = await LocationHelper.current();
    final placesF = _places(PlaceQuery(
      lat: pos?.latitude ?? LocationHelper.skarduLat,
      lng: pos?.longitude ?? LocationHelper.skarduLng,
      radiusKm: 80,
      limit: 12,
    ));
    final h = await hotelsF;
    if (h.isErr) error.value = h.failureOrNull?.message;
    final list = h.dataOrNull ?? const <Hotel>[];
    if (list.isNotEmpty) {
      featured.assignAll(list);
    } else if (h.isOk) {
      // no featured hotels yet: show the top rated ones instead
      final all = await _hotels(const HotelFilter(sort: 'rating'));
      featured.assignAll((all.dataOrNull ?? const <Hotel>[]).take(8));
    }
    (await roadsF).fold((_) {}, roads.assignAll);
    (await placesF).fold((_) {}, nearby.assignAll);
    loading.value = false;
  }
}
