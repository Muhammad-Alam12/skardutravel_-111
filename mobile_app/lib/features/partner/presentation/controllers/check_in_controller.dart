import 'package:get/get.dart';
import 'package:skardu_travel/core/error/failures.dart';
import 'package:skardu_travel/core/network/network_info.dart';
import 'package:skardu_travel/core/widgets/snack.dart';
import 'package:skardu_travel/features/bookings/domain/entities/booking.dart';
import 'package:skardu_travel/features/bookings/domain/usecases/booking_usecases.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain/repositories/partner_repository.dart';

/// QR check-in. Offline: the code is kept on the device and retried, and the host can SMS the guest.
class CheckInController extends GetxController {
  CheckInController(this._checkIn, this._partner, this._network);
  final CheckInByCode _checkIn;
  final PartnerRepository _partner;
  final NetworkInfoImpl _network;

  final busy = false.obs;
  final last = Rxn<Booking>();
  final pending = <String>[].obs;
  final lastOfflineCode = RxnString();
  String? _lastScanned;
  Worker? _worker;

  @override
  void onInit() {
    super.onInit();
    pending.assignAll(_partner.pendingCheckIns());
    _worker = ever<bool>(_network.online, (on) {
      if (on) retryPending();
    });
  }

  /// Called for every detected QR; ignores repeats of the same code.
  Future<void> onScanned(String raw) async {
    final code = raw.trim();
    if (code.isEmpty || busy.value || code == _lastScanned) return;
    _lastScanned = code;
    await checkIn(code);
  }

  Future<void> checkIn(String code) async {
    busy.value = true;
    lastOfflineCode.value = null;
    final r = await _checkIn(code.trim().toUpperCase());
    busy.value = false;
    await r.fold((f) async {
      if (f is NetworkFailure) {
        await _partner.addPendingCheckIn(code);
        pending.assignAll(_partner.pendingCheckIns());
        lastOfflineCode.value = code;
        Snack.info('Offline: check-in saved and will be sent when you are back online.');
      } else {
        _lastScanned = null;
        Snack.error(f.message);
      }
    }, (b) async {
      last.value = b;
      Snack.ok('${b.guestName ?? 'Guest'} checked in (${b.code})');
    });
  }

  Future<void> retryPending() async {
    for (final code in List<String>.from(pending)) {
      final r = await _checkIn(code);
      if (r.isOk || (r.failureOrNull is ServerFailure)) {
        await _partner.removePendingCheckIn(code);
      }
    }
    pending.assignAll(_partner.pendingCheckIns());
  }

  /// SMS fallback while offline: lets the host text the guest (or anyone) the check-in code.
  Future<void> smsFallback(String code, {String? phone}) async {
    final uri = Uri(
      scheme: 'sms',
      path: phone ?? '',
      queryParameters: {'body': 'Skardu Travel check-in: booking $code arrived ${DateTime.now().toLocal().toString().substring(0, 16)}'},
    );
    if (!await launchUrl(uri)) Snack.error('No SMS app found');
  }

  void resetScan() => _lastScanned = null;

  @override
  void onClose() {
    _worker?.dispose();
    super.onClose();
  }
}
