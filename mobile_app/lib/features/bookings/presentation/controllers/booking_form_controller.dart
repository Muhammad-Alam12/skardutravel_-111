import 'package:get/get.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/constants/app_strings.dart';
import 'package:skardu_travel/core/utils/id.dart';
import 'package:skardu_travel/core/widgets/snack.dart';
import 'package:skardu_travel/features/home/presentation/controllers/shell_controller.dart';

import '../../domain/entities/booking.dart';
import '../../domain/entities/booking_draft.dart';
import '../../domain/repositories/bookings_repository.dart';
import '../../domain/usecases/booking_usecases.dart';

class BookingFormController extends GetxController {
  BookingFormController(this._create, this._promo);
  final CreateBooking _create;
  final ValidatePromo _promo;

  late final BookingDraft draft;
  final units = 1.obs; // rooms for hotels
  final guests = 1.obs;
  final paymentMethod = 'cash'.obs;
  final promo = Rxn<Promo>();
  final promoError = RxnString();
  final submitting = false.obs;
  final startDate = Rxn<DateTime>();
  final endDate = Rxn<DateTime>(); // rentals
  final selectedExtras = <String>{}.obs; // hotel meal plans / services

  /// Reused for retries so the server never creates the same booking twice.
  final String clientRef = newClientRef();

  static const paymentMethods = <String, String>{
    'cash': 'Cash on arrival',
    'jazzcash_manual': 'JazzCash (send proof)',
    'easypaisa_manual': 'Easypaisa (send proof)',
    'bank_transfer': 'Bank transfer (send proof)',
  };

  @override
  void onInit() {
    super.onInit();
    draft = Get.arguments as BookingDraft;
    units.value = draft.roomsCount;
    guests.value = draft.guests;
    startDate.value = draft.startDate ?? (draft.type == 'hotel' ? null : DateTime.now().add(const Duration(days: 1)));
    if (draft.type == 'rental') endDate.value = draft.endDate ?? startDate.value;
  }

  bool get isRental => draft.type == 'rental';

  /// Rental days, inclusive (same day = 1).
  int get rentalDays {
    final s = startDate.value, e = endDate.value;
    if (s == null || e == null) return 1;
    final d = DateTime(e.year, e.month, e.day).difference(DateTime(s.year, s.month, s.day)).inDays + 1;
    return d < 1 ? 1 : d;
  }

  void setRentalDates(DateTime start, DateTime end) {
    startDate.value = start;
    endDate.value = end.isBefore(start) ? start : end;
  }

  void toggleExtra(String name, bool on) => on ? selectedExtras.add(name) : selectedExtras.remove(name);

  double get extrasTotal =>
      draft.extraOptions.where((e) => selectedExtras.contains(e.name)).fold(0.0, (sum, e) => sum + e.price);

  double get subtotal {
    if (draft.type == 'hotel') return draft.unitPrice * units.value + extrasTotal;
    if (isRental) return draft.unitPrice * rentalDays;
    if (draft.pricePerGuest) return draft.unitPrice * guests.value;
    return draft.unitPrice;
  }

  double get promoDiscount => promo.value?.discountFor(subtotal) ?? 0;
  double get offerDiscount => draft.offerPercent > 0 ? subtotal * draft.offerPercent / 100 : 0;

  /// The server applies the single best deal (promo code or offer), never both.
  bool get offerWins => offerDiscount > promoDiscount;
  double get discount => offerWins ? offerDiscount : promoDiscount;
  double get total => subtotal - discount;

  Future<void> applyPromo(String code) async {
    promoError.value = null;
    promo.value = null;
    if (code.trim().isEmpty) return;
    final r = await _promo(code);
    r.fold((f) => promoError.value = f.message, (p) => promo.value = p);
  }

  Future<void> submit(String notes) async {
    submitting.value = true;
    final r = await _create(CreateBookingParams(
      type: draft.type,
      title: draft.title,
      roomId: draft.roomId,
      roomsCount: draft.type == 'hotel' ? units.value : null,
      checkIn: draft.checkIn,
      checkOut: draft.checkOut,
      fixedRouteId: draft.fixedRouteId,
      tourId: draft.tourId,
      startDate: draft.type == 'hotel' ? null : startDate.value,
      endDate: isRental ? endDate.value : null,
      vehicleId: draft.vehicleId,
      offerId: draft.offerId,
      extras: draft.type == 'hotel' ? selectedExtras.toList() : const [],
      guests: guests.value,
      paymentMethod: paymentMethod.value,
      promoCode: promo.value?.code,
      notes: notes,
      clientRef: clientRef,
    ));
    submitting.value = false;
    r.fold((f) => Snack.error(f.message), (b) {
      if (b.queued) {
        Snack.info(AppStrings.queuedBooking);
        Get.offAllNamed(Routes.shell, arguments: ShellController.tripsTab);
      } else {
        Snack.ok('Booking ${b.code} created');
        Get.offNamedUntil(Routes.bookingDetail, (route) => route.settings.name == Routes.shell, arguments: b);
      }
    });
  }
}
