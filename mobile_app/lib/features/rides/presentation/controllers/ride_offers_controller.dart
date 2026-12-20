import 'dart:async';

import 'package:get/get.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/network/realtime_service.dart';
import 'package:skardu_travel/core/widgets/snack.dart';

import '../../domain/entities/ride.dart';
import '../../domain/repositories/rides_repository.dart';
import '../../domain/usecases/ride_usecases.dart';

class RideOffersController extends GetxController {
  RideOffersController(this._offers, this._accept, this._repo, this._realtime);
  final GetRideOffers _offers;
  final AcceptRideOffer _accept;
  final RidesRepository _repo;
  final RealtimeService _realtime;

  late final RideRequest request;
  final offers = <RideOffer>[].obs;
  final loading = false.obs;
  final busy = false.obs;
  Timer? _poll;
  StreamSubscription<Map<String, dynamic>>? _sub;

  @override
  void onInit() {
    super.onInit();
    request = Get.arguments as RideRequest;
    load();
    _poll = Timer.periodic(const Duration(seconds: 10), (_) => load(silent: true));
    _sub = _realtime.ofType('notification').listen((_) => load(silent: true));
  }

  Future<void> load({bool silent = false}) async {
    if (!silent) loading.value = true;
    final r = await _offers(request.id);
    loading.value = false;
    r.fold((f) {
      if (!silent) Snack.error(f.message);
    }, offers.assignAll);
  }

  Future<void> accept(RideOffer o) async {
    busy.value = true;
    final r = await _accept(o.id);
    busy.value = false;
    r.fold((f) => Snack.error(f.message), (booking) {
      Snack.ok('Ride booked with ${o.driverName ?? 'driver'}');
      Get.offNamedUntil(Routes.bookingDetail, (route) => route.settings.name == Routes.shell, arguments: booking);
    });
  }

  Future<void> cancel() async {
    busy.value = true;
    final r = await _repo.cancelRequest(request.id);
    busy.value = false;
    r.fold((f) => Snack.error(f.message), (_) {
      Snack.info('Ride request cancelled');
      Get.back();
    });
  }

  @override
  void onClose() {
    _poll?.cancel();
    _sub?.cancel();
    super.onClose();
  }
}
