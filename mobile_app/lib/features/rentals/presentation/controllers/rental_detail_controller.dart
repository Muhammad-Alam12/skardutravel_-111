import 'package:get/get.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/features/bookings/domain/entities/booking_draft.dart';

import '../../domain/entities/rental.dart';
import '../../domain/usecases/rental_usecases.dart';

/// Rental detail: pick dates, see availability and the total, then book.
class RentalDetailController extends GetxController {
  RentalDetailController(this._detail, {Object? argument}) : _arg = argument;
  final GetRentalDetail _detail;
  final Object? _arg;

  late final int carId;
  final car = Rxn<RentalCar>();
  final loading = false.obs;
  final error = RxnString();
  final start = DateTime.now().add(const Duration(days: 1)).obs;
  final end = DateTime.now().add(const Duration(days: 2)).obs;

  int get days => rentalDays(start.value, end.value);

  @override
  void onInit() {
    super.onInit();
    final a = _arg;
    if (a is RentalCar) car.value = a;
    carId = a is RentalCar ? a.id : (a is int ? a : 0);
    load();
  }

  Future<void> load() async {
    if (carId <= 0) {
      error.value = 'Vehicle not found';
      return;
    }
    loading.value = true;
    error.value = null;
    final r = await _detail(RentalDetailParams(carId, start: start.value, end: end.value));
    loading.value = false;
    r.fold((f) {
      if (car.value == null) error.value = f.message;
    }, (c) => car.value = c);
  }

  void setDates(DateTime s, DateTime e) {
    start.value = s;
    end.value = e.isBefore(s) ? s : e;
    load();
  }

  /// Server total when it matches the chosen dates, else the local estimate.
  double get total {
    final c = car.value;
    if (c == null) return 0;
    if (c.total != null && c.days == days) return c.total!;
    return c.priceFor(days);
  }

  bool get available => car.value?.available ?? true;

  void book() {
    final c = car.value;
    if (c == null || !available) return;
    final offer = c.bestOffer;
    Get.toNamed(Routes.bookingForm,
        arguments: BookingDraft(
          type: 'rental',
          title: 'Rent ${c.makeModel}',
          unitPrice: c.dailyRate,
          vehicleId: c.id,
          startDate: start.value,
          endDate: end.value,
          guests: 1,
          maxUnits: c.seats,
          offerPercent: offer?.discountPercent ?? 0,
          offerTitle: offer?.title,
        ));
  }
}
