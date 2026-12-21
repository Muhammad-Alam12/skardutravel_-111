import 'package:skardu_travel/core/utils/json.dart';

/// A problem the traveler reported on a booking (a dispute support resolves).
class ProblemReport {
  final int id;
  final int bookingId;
  final String reason;
  final String status; // open | resolved | refunded
  final String? resolution;
  final DateTime? createdAt;
  const ProblemReport({
    required this.id,
    required this.bookingId,
    required this.reason,
    this.status = 'open',
    this.resolution,
    this.createdAt,
  });

  bool get isOpen => status == 'open';

  factory ProblemReport.fromJson(Map<String, dynamic> j) => ProblemReport(
        id: asInt(j['id']),
        bookingId: asInt(j['booking_id']),
        reason: asString(j['reason']),
        status: asString(j['status'], 'open'),
        resolution: asStringOrNull(j['resolution']),
        createdAt: asDateTime(j['created_at']),
      );
}
