import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/realtime_service.dart';
import 'package:skardu_travel/core/utils/location.dart';
import 'package:skardu_travel/core/widgets/snack.dart';

import '../../domain/entities/ride.dart';
import '../../domain/repositories/rides_repository.dart';

/// Driver mode: go online (shares location), see open requests, send fare offers,
/// manage vehicles and fixed routes.
class DriverController extends GetxController {
  DriverController(this._repo, this._realtime);
  final RidesRepository _repo;
  final RealtimeService _realtime;

  final online = false.obs;
  final requests = <RideRequest>[].obs;
  final vehicles = <Vehicle>[].obs;
  final routes = <FixedRoute>[].obs;
  final loading = false.obs;
  final radiusKm = 30.0.obs;
  Position? _last;
  StreamSubscription<Position>? _posSub;
  Timer? _refresh;

  @override
  void onInit() {
    super.onInit();
    loadAll();
  }

  Future<void> loadAll() async {
    loading.value = true;
    await Future.wait([loadVehicles(), loadRoutes(), loadRequests()]);
    loading.value = false;
  }

  Future<void> loadVehicles() async => (await _repo.vehicles()).fold((_) {}, vehicles.assignAll);
  Future<void> loadRoutes() async => (await _repo.myRoutes()).fold((_) {}, routes.assignAll);

  Future<void> loadRequests() async {
    final pos = _last ?? await LocationHelper.current();
    _last = pos;
    final lat = pos?.latitude ?? LocationHelper.skarduLat;
    final lng = pos?.longitude ?? LocationHelper.skarduLng;
    (await _repo.openRequests(lat, lng, radiusKm.value)).fold((_) {}, requests.assignAll);
  }

  Future<void> toggleOnline(bool value) async {
    if (value && !await LocationHelper.ensurePermission()) {
      Snack.error('Location permission is needed to go online');
      return;
    }
    final pos = await LocationHelper.current();
    _last = pos ?? _last;
    final r = await _repo.setDriverState(value, pos?.latitude, pos?.longitude);
    r.fold((f) => Snack.error(f.message), (_) {
      online.value = value;
      value ? _startTracking() : _stopTracking();
    });
  }

  void _startTracking() {
    _posSub?.cancel();
    _posSub = LocationHelper.stream(distanceFilter: 50).listen((p) {
      _last = p;
      _repo.setDriverState(true, p.latitude, p.longitude);
      _realtime.sendLocation(lat: p.latitude, lng: p.longitude);
    }, onError: (Object _) {});
    _refresh?.cancel();
    _refresh = Timer.periodic(const Duration(seconds: 20), (_) => loadRequests());
  }

  void _stopTracking() {
    _posSub?.cancel();
    _posSub = null;
    _refresh?.cancel();
  }

  Future<bool> makeOffer(RideRequest req, int vehicleId, double fare, String message) async {
    final r = await _repo.makeOffer(req.id, vehicleId, fare, message);
    return r.fold((f) {
      Snack.error(f.message);
      return false;
    }, (_) {
      Snack.ok('Offer sent');
      return true;
    });
  }

  Future<bool> addVehicle(Map<String, dynamic> body) async {
    final r = await _repo.addVehicle(body);
    return r.fold((f) {
      Snack.error(f.message);
      return false;
    }, (v) {
      vehicles.add(v);
      Snack.ok('Vehicle added. It will be verified by our team.');
      return true;
    });
  }

  Future<bool> updateVehicle(int id, Map<String, dynamic> body) async {
    final r = await _repo.updateVehicle(id, body);
    return r.fold((f) {
      Snack.error(f.message);
      return false;
    }, (v) {
      final i = vehicles.indexWhere((x) => x.id == id);
      if (i >= 0) vehicles[i] = v;
      Snack.ok('Vehicle updated');
      return true;
    });
  }

  Future<void> deleteVehicle(Vehicle v) async {
    final r = await _repo.deleteVehicle(v.id);
    r.fold((f) => Snack.error(f.message), (_) => vehicles.remove(v));
  }

  Future<bool> addRoute(Map<String, dynamic> body) async {
    final r = await _repo.addRoute(body);
    return r.fold((f) {
      Snack.error(f.message);
      return false;
    }, (_) {
      loadRoutes();
      return true;
    });
  }

  Future<void> deleteRoute(FixedRoute route) async {
    final r = await _repo.deleteRoute(route.id);
    r.fold((f) => Snack.error(f.message), (_) => routes.remove(route));
  }

  @override
  void onClose() {
    _stopTracking();
    super.onClose();
  }
}
