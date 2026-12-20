import 'dart:async';

import 'package:get/get.dart';
import 'package:skardu_travel/core/offline/offline_queue.dart';
import 'package:skardu_travel/core/usecase/usecase.dart';

import '../../domain/entities/booking.dart';
import '../../domain/usecases/booking_usecases.dart';

/// "Trips" tab: the user's bookings, upcoming first.
class TripsController extends GetxController {
  TripsController(this._mine, this._queue);
  final GetMyBookings _mine;
  final OfflineQueueService _queue;

  final bookings = <Booking>[].obs;
  final loading = false.obs;
  final error = RxnString();
  StreamSubscription<Map<String, dynamic>>? _sub;

  List<Booking> get upcoming => bookings.where((b) => b.isActive).toList();
  List<Booking> get past => bookings.where((b) => !b.isActive).toList();

  @override
  void onInit() {
    super.onInit();
    load();
    _sub = _queue.delivered.listen((e) {
      if (e['kind'] == QueueKind.booking) load();
    });
  }

  Future<void> load() async {
    loading.value = true;
    error.value = null;
    final r = await _mine(const NoParams());
    loading.value = false;
    r.fold((f) => error.value = f.message, bookings.assignAll);
  }

  @override
  void onClose() {
    _sub?.cancel();
    super.onClose();
  }
}
