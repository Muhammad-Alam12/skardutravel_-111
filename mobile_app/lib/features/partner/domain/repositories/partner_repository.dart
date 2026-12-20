import 'package:skardu_travel/core/utils/result.dart';

import '../entities/earnings.dart';

abstract class PartnerRepository {
  Future<Result<Earnings>> earnings();

  /// Check-in codes scanned while offline, retried later.
  List<String> pendingCheckIns();
  Future<void> addPendingCheckIn(String code);
  Future<void> removePendingCheckIn(String code);
}
