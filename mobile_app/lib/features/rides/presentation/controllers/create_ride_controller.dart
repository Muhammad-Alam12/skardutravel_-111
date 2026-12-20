import 'package:get/get.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/utils/location.dart';
import 'package:skardu_travel/core/widgets/snack.dart';
import 'package:skardu_travel/features/map/domain/entities/map_entities.dart';
import 'package:skardu_travel/features/map/domain/usecases/map_usecases.dart';

import '../../domain/repositories/rides_repository.dart';
import '../../domain/usecases/ride_usecases.dart';

class CreateRideController extends GetxController {
  CreateRideController(this._create, this._geocode);
  final CreateRideRequest _create;
  final Geocode _geocode;

  final pickup = Rxn<GeoPoint>();
  final drop = Rxn<GeoPoint>();
  final vehicleType = 'car'.obs;
  final passengers = 1.obs;
  final departAt = Rxn<DateTime>();
  final suggestions = <GeoPoint>[].obs;
  final submitting = false.obs;

  static const vehicleTypes = ['car', 'jeep', '4x4', 'coaster', 'bike'];

  Future<void> useMyLocation() async {
    final p = await LocationHelper.current();
    if (p == null) {
      Snack.error('Could not get your location');
      return;
    }
    pickup.value = GeoPoint(name: 'My location', lat: p.latitude, lng: p.longitude);
  }

  Future<void> searchPlace(String q) async {
    if (q.trim().length < 2) {
      suggestions.clear();
      return;
    }
    final r = await _geocode(q.trim());
    r.fold((_) => suggestions.clear(), suggestions.assignAll);
  }

  Future<void> submit(double fare) async {
    final p = pickup.value, d = drop.value;
    if (p == null || d == null) {
      Snack.error('Choose pickup and drop-off');
      return;
    }
    submitting.value = true;
    final r = await _create(NewRideRequest(
      pickupName: p.name,
      pickupLat: p.lat,
      pickupLng: p.lng,
      dropName: d.name,
      dropLat: d.lat,
      dropLng: d.lng,
      vehicleType: vehicleType.value,
      passengers: passengers.value,
      departAt: departAt.value,
      proposedFare: fare,
    ));
    submitting.value = false;
    r.fold((f) => Snack.error(f.message), (req) {
      Snack.ok('Request sent. Drivers will send you offers.');
      Get.offNamed(Routes.rideOffers, arguments: req);
    });
  }
}
