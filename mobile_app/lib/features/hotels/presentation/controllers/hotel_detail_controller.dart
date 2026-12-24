import 'package:get/get.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/features/bookings/domain/entities/booking.dart';
import 'package:skardu_travel/features/bookings/domain/entities/booking_draft.dart';
import 'package:skardu_travel/features/offers/domain/entities/offer.dart';
import 'package:skardu_travel/features/offers/presentation/controllers/offers_store.dart';

import '../../domain/entities/hotel.dart';
import '../../domain/usecases/hotel_usecases.dart';

class HotelDetailController extends GetxController {
  HotelDetailController(this._getDetail);
  final GetHotelDetail _getDetail;

  late final int hotelId;
  final hotel = Rxn<Hotel>();
  final loading = false.obs;
  final error = RxnString();
  final checkIn = DateTime.now().add(const Duration(days: 1)).obs;
  final checkOut = DateTime.now().add(const Duration(days: 2)).obs;
  final guests = 2.obs;

  /// The room picked with "Select" (the sticky "Book now" books it).
  final selectedRoomId = RxnInt();

  Room? get selectedRoom {
    final rooms = hotel.value?.rooms ?? const <Room>[];
    return rooms.firstWhereOrNull((r) => r.id == selectedRoomId.value && !r.soldOut) ??
        rooms.firstWhereOrNull((r) => !r.soldOut);
  }

  void selectRoom(Room r) => selectedRoomId.value = r.id;

  int get nights => checkOut.value.difference(checkIn.value).inDays.clamp(1, 60);

  @override
  void onInit() {
    super.onInit();
    final a = Get.arguments;
    hotelId = a is Hotel ? a.id : (a is int ? a : int.tryParse('${Get.parameters['id']}') ?? 0);
    if (a is Hotel) hotel.value = a;
    load();
  }

  Future<void> load() async {
    loading.value = true;
    error.value = null;
    final r = await _getDetail(HotelDetailParams(hotelId, checkIn: checkIn.value, checkOut: checkOut.value));
    loading.value = false;
    r.fold((f) => error.value = f.message, (h) => hotel.value = h);
  }

  void setDates(DateTime inDate, DateTime outDate) {
    checkIn.value = inDate;
    checkOut.value = outDate.isAfter(inDate) ? outDate : inDate.add(const Duration(days: 1));
    load();
  }

  double estimate(Room room) => room.nightlyTotal ?? room.pricePerNight * nights;

  /// Live offers on this hotel (from the app-wide offers cache).
  List<Offer> get offers =>
      Get.isRegistered<OffersStore>() ? Get.find<OffersStore>().forTarget('hotel', hotelId) : const [];

  void book(Room room) {
    final h = hotel.value;
    if (h == null) return;
    Get.toNamed(Routes.bookingForm,
        arguments: BookingDraft(
          type: 'hotel',
          title: '${h.name} - ${room.name}',
          unitPrice: estimate(room),
          roomId: room.id,
          roomsCount: 1,
          checkIn: checkIn.value,
          checkOut: checkOut.value,
          guests: guests.value,
          maxUnits: room.available,
          extraOptions: h.extras.map((e) => BookingExtra(e.name, e.price)).toList(),
          offerPercent: Offer.best(offers)?.discountPercent ?? 0,
          offerTitle: Offer.best(offers)?.title,
        ));
  }
}
