import 'package:flutter/widgets.dart' show EdgeInsets;
import 'package:flutter_map/flutter_map.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';
import 'package:skardu_travel/core/storage/local_storage.dart';
import 'package:skardu_travel/core/usecase/usecase.dart';
import 'package:skardu_travel/features/roads/domain/entities/road_status.dart';
import 'package:skardu_travel/features/roads/domain/usecases/road_usecases.dart';
import 'package:skardu_travel/core/utils/location.dart';
import 'package:skardu_travel/core/widgets/snack.dart';
import 'package:skardu_travel/features/extras/domain/entities/extras_entities.dart';
import 'package:skardu_travel/features/extras/domain/repositories/extras_repository.dart';
import 'package:skardu_travel/features/places/data/datasources/places_remote_data_source.dart';
import 'package:skardu_travel/features/places/domain/entities/place.dart';
import 'package:skardu_travel/features/places/domain/usecases/place_usecases.dart';

import '../../domain/entities/map_entities.dart';
import '../../domain/usecases/map_usecases.dart';

class TravelMapController extends GetxController {
  TravelMapController(this._places, this._categories, this._route, this._extras, {GetRoads? roads, LocalStorage? storage})
      : _roads = roads,
        _storage = storage;
  final GetPlaces _places;
  final GetRoads? _roads;
  final LocalStorage? _storage;
  final GetPlaceCategories _categories;
  final GetRoute _route;
  final ExtrasRepository _extras;

  final mapController = MapController();
  final places = <Place>[].obs;
  final categories = <String>[].obs;
  final category = RxnString();
  final selected = Rxn<Place>();
  final myLocation = Rxn<LatLng>();
  final route = Rxn<RouteResult>();
  final fuel = Rxn<FuelInfo>();
  final loading = false.obs;

  /// Road status reports shown as coloured dots and in the bottom sheet.
  final roads = <RoadStatus>[].obs;

  /// True once the traveller has saved a map region for offline use.
  final offlineSaved = false.obs;

  static const skardu = LatLng(LocationHelper.skarduLat, LocationHelper.skarduLng);

  /// Food & handicraft categories shown first as quick chips.
  static const featuredCategories = ['hotel', 'fuel', 'hospital', 'restaurant', 'cafe', 'local_food', 'handicraft', 'viewpoint', 'lake'];

  @override
  void onInit() {
    super.onInit();
    final a = Get.arguments;
    if (a is Place) selected.value = a;
    _categories(const NoParams()).then((r) => r.fold((_) => categories.assignAll(featuredCategories), (list) {
          final ordered = [...featuredCategories, ...list.where((c) => !featuredCategories.contains(c))];
          categories.assignAll(ordered);
        }));
    loadPlaces();
    loadRoads();
    refreshOfflineState();
    locate(move: a is! Place);
  }

  Future<void> loadRoads() async {
    final get = _roads;
    if (get == null) return;
    (await get(const NoParams())).fold((_) {}, (list) {
      // problems first, then open roads
      final sorted = [...list]..sort((a, b) => (a.isProblem ? 0 : 1).compareTo(b.isProblem ? 0 : 1));
      roads.assignAll(sorted);
    });
  }

  void refreshOfflineState() {
    try {
      offlineSaved.value = (_storage?.downloadedRegions ?? const []).isNotEmpty;
    } catch (_) {
      offlineSaved.value = false;
    }
  }

  void focus(double lat, double lng, {double zoom = 11}) {
    try {
      mapController.move(LatLng(lat, lng), zoom);
    } catch (_) {}
  }

  Future<void> locate({bool move = true}) async {
    final p = await LocationHelper.current();
    if (p == null) return;
    myLocation.value = LatLng(p.latitude, p.longitude);
    if (move) {
      try {
        mapController.move(myLocation.value!, 12);
      } catch (_) {}
    }
  }

  Future<void> loadPlaces() async {
    loading.value = true;
    final center = myLocation.value ?? skardu;
    final r = await _places(PlaceQuery(
      category: category.value,
      lat: center.latitude,
      lng: center.longitude,
      radiusKm: 300,
      limit: 300,
    ));
    loading.value = false;
    r.fold((f) => Snack.error(f.message), places.assignAll);
  }

  void setCategory(String? c) {
    category.value = c;
    loadPlaces();
  }

  void select(Place? p) => selected.value = p;

  Future<void> routeTo(Place p) async {
    final from = myLocation.value ?? skardu;
    loading.value = true;
    final r = await _route(RouteParams(from.latitude, from.longitude, p.lat, p.lng));
    loading.value = false;
    r.fold((f) => Snack.error(f.message), (res) {
      route.value = res;
      if (res.geometry.length > 1) {
        try {
          mapController.fitCamera(CameraFit.coordinates(
            coordinates: res.geometry.map((e) => LatLng(e[0], e[1])).toList(),
            padding: const EdgeInsets.all(48),
          ));
        } catch (_) {}
      }
    });
    final fr = await _extras.fuelAlongRoute(from.latitude, from.longitude, p.lat, p.lng);
    fr.fold((_) => fuel.value = null, (f) => fuel.value = f);
  }

  void clearRoute() {
    route.value = null;
    fuel.value = null;
  }
}
