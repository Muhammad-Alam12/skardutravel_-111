import 'package:get/get.dart';

import '../../domain/entities/rental.dart';
import '../../domain/entities/rental_filter.dart';
import '../../domain/usecases/rental_usecases.dart';

/// "Rent a car": list with filters (city, type, driver, seats, price, dates, sort).
class RentalsController extends GetxController {
  RentalsController(this._rentals);
  final GetRentals _rentals;

  final filter = const RentalFilter().obs;
  final cars = <RentalCar>[].obs;
  final loading = false.obs;
  final error = RxnString();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    loading.value = true;
    error.value = null;
    final r = await _rentals(filter.value);
    loading.value = false;
    r.fold((f) => error.value = f.message, cars.assignAll);
  }

  void apply(RentalFilter f) {
    filter.value = f;
    load();
  }

  /// "with driver" / "self-drive" / null = any.
  void setDrive(String? mode) => apply(filter.value.copyWith(
        clearDrive: true,
      ).copyWith(withDriver: mode == 'driver' ? true : null, selfDrive: mode == 'self' ? true : null));

  String? get driveMode => filter.value.withDriver == true ? 'driver' : (filter.value.selfDrive == true ? 'self' : null);
}
