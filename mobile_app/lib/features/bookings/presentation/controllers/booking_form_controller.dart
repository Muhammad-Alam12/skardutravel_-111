import 'package:get/get.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/constants/app_strings.dart';
import 'package:skardu_travel/core/utils/id.dart';
import 'package:skardu_travel/core/widgets/snack.dart';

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
  }

  double get subtotal {
    if (draft.type == 'hotel') return draft.unitPrice * units.value;
    if (draft.pricePerGuest) return draft.unitPrice * guests.value;
    return draft.unitPrice;
  }

  double get discount => promo.value?.discountFor(subtotal) ?? 0;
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
        Get.offAllNamed(Routes.shell, arguments: 2);
      } else {
        Snack.ok('Booking ${b.code} created');
        Get.offNamedUntil(Routes.bookingDetail, (route) => route.settings.name == Routes.shell, arguments: b);
      }
    });
  }
}
