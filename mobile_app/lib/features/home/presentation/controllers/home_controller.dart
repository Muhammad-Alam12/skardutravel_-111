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

  /// Every section loads at the same time and shows up as soon as it arrives.
  Future<void> load() async {
    loading.value = true;
    error.value = null;
    if (Get.isRegistered<OffersStore>()) Get.find<OffersStore>().refreshIfStale(const Duration(minutes: 2));
    await Future.wait([_loadHotels(), _loadRoads(), _loadPlaces()]);
    loading.value = false;
  }

  Future<void> _loadHotels() async {
    final h = await _hotels(const HotelFilter(featuredOnly: true, sort: 'rating'));
    if (h.isErr && featured.isEmpty) error.value = h.failureOrNull?.message;
    final list = h.dataOrNull ?? const <Hotel>[];
    if (list.isNotEmpty) {
      featured.assignAll(list);
    } else if (h.isOk) {
      // no featured hotels yet: show the top rated ones instead
      final all = await _hotels(const HotelFilter(sort: 'rating'));
      featured.assignAll((all.dataOrNull ?? const <Hotel>[]).take(8));
    }
  }

  Future<void> _loadRoads() async => (await _roads(const NoParams())).fold((_) {}, roads.assignAll);

  Future<void> _loadPlaces() async {
    // a quick last-known fix (never waits for GPS); Skardu centre otherwise
    final pos = await LocationHelper.quick();
    final r = await _places(PlaceQuery(
      lat: pos?.latitude ?? LocationHelper.skarduLat,
      lng: pos?.longitude ?? LocationHelper.skarduLng,
      radiusKm: 80,
      limit: 12,
    ));
    r.fold((_) {}, nearby.assignAll);
  }
}
