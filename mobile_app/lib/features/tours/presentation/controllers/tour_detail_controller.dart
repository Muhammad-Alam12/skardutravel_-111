import 'package:get/get.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/features/bookings/domain/entities/booking_draft.dart';
import 'package:skardu_travel/features/offers/presentation/controllers/offers_store.dart';

import '../../domain/entities/tour.dart';
import '../../domain/usecases/tour_usecases.dart';

class TourDetailController extends GetxController {
  TourDetailController(this._getTour);
  final GetTour _getTour;

  final tour = Rxn<Tour>();
  final error = RxnString();

  @override
  void onInit() {
    super.onInit();
    final a = Get.arguments;
    if (a is Tour) tour.value = a;
    _id = a is Tour ? a.id : (a is int ? a : 0);
    load();
  }

  int _id = 0;

  /// (Re)loads the tour; shows an error only when nothing is on screen yet.
  Future<void> load() async {
    if (_id <= 0) {
      error.value = 'Tour not found';
      return;
    }
    error.value = null;
    final r = await _getTour(_id);
    r.fold((f) {
      if (tour.value == null) error.value = f.message;
    }, (t) => tour.value = t);
  }

  void book() {
    final t = tour.value;
    if (t == null) return;
    final offer = Get.isRegistered<OffersStore>() ? Get.find<OffersStore>().bestFor('tour', t.id) : null;
    Get.toNamed(Routes.bookingForm,
        arguments: BookingDraft(
          type: 'tour',
          title: t.title,
          unitPrice: t.pricePerPerson,
          tourId: t.id,
          guests: 1,
          pricePerGuest: true,
          startDate: DateTime.now().add(const Duration(days: 3)),
          offerPercent: offer?.discountPercent ?? 0,
          offerTitle: offer?.title,
        ));
  }
}
