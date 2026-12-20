import 'package:get/get.dart';
import 'package:skardu_travel/core/usecase/usecase.dart';
import 'package:skardu_travel/core/utils/result.dart';
import 'package:skardu_travel/core/widgets/snack.dart';
import 'package:skardu_travel/features/bookings/domain/entities/booking.dart';
import 'package:skardu_travel/features/bookings/domain/repositories/bookings_repository.dart';
import 'package:skardu_travel/features/bookings/domain/usecases/booking_usecases.dart';

/// Bookings made with this partner (host, driver or guide).
class PartnerBookingsController extends GetxController {
  PartnerBookingsController(this._list, this._repo);
  final GetPartnerBookings _list;
  final BookingsRepository _repo;

  final bookings = <Booking>[].obs;
  final loading = false.obs;
  final busyId = RxnInt();
  final error = RxnString();
  final filter = 'pending'.obs;

  static const filters = ['pending', 'confirmed', 'checked_in', 'completed', 'all'];

  List<Booking> get visible => filter.value == 'all' ? bookings : bookings.where((b) => b.status == filter.value).toList();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    loading.value = true;
    error.value = null;
    final r = await _list(const NoParams());
    loading.value = false;
    r.fold((f) => error.value = f.message, bookings.assignAll);
  }

  Future<void> _act(Booking b, Future<Result<Booking>> Function(int) action, String done) async {
    busyId.value = b.id;
    final r = await action(b.id);
    busyId.value = null;
    r.fold((f) => Snack.error(f.message), (nb) {
      final i = bookings.indexWhere((x) => x.id == nb.id);
      if (i >= 0) bookings[i] = nb;
      Snack.ok(done);
    });
  }

  Future<void> confirm(Booking b) => _act(b, _repo.confirm, 'Booking ${b.code} confirmed');
  Future<void> reject(Booking b) => _act(b, _repo.reject, 'Booking ${b.code} rejected');
  Future<void> complete(Booking b) => _act(b, _repo.complete, 'Booking ${b.code} completed');
  Future<void> markPaid(Booking b) => _act(b, _repo.markPaid, 'Payment marked as received');
}
