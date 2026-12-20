import 'package:get/get.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/usecase/usecase.dart';
import 'package:skardu_travel/features/bookings/domain/entities/booking_draft.dart';

import '../../domain/entities/ride.dart';
import '../../domain/usecases/ride_usecases.dart';

class RidesController extends GetxController {
  RidesController(this._search, this._mine);
  final SearchFixedRoutes _search;
  final GetMyRideRequests _mine;

  final routes = <FixedRoute>[].obs;
  final requests = <RideRequest>[].obs;
  final loading = false.obs;
  final error = RxnString();
  String? from;
  String? to;

  @override
  void onInit() {
    super.onInit();
    searchRoutes();
    loadRequests();
  }

  Future<void> searchRoutes({String? from, String? to}) async {
    this.from = from;
    this.to = to;
    loading.value = true;
    error.value = null;
    final r = await _search(RouteSearch(from: from, to: to));
    loading.value = false;
    r.fold((f) => error.value = f.message, routes.assignAll);
  }

  Future<void> loadRequests() async {
    final r = await _mine(const NoParams());
    r.fold((_) {}, requests.assignAll);
  }

  void bookRoute(FixedRoute route) => Get.toNamed(Routes.bookingForm,
      arguments: BookingDraft(
        type: 'ride',
        title: '${route.fromName} → ${route.toName}',
        unitPrice: route.fare,
        fixedRouteId: route.id,
        guests: 1,
        startDate: DateTime.now().add(const Duration(days: 1)),
      ));
}
