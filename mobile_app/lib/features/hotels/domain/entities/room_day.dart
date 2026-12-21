import 'package:skardu_travel/core/utils/json.dart';

/// One night on a room's availability calendar (GET /rooms/{id}/calendar).
class RoomDay {
  final DateTime day;
  final int available;
  final int booked;
  final int blocked;
  final int quantity;
  const RoomDay({required this.day, this.available = 0, this.booked = 0, this.blocked = 0, this.quantity = 0});

  bool get isFull => available <= 0;
  bool get hasBlock => blocked > 0;
  bool get hasBooking => booked > 0;

  factory RoomDay.fromJson(Map<String, dynamic> j) {
    final d = asDateTime(j['day']) ?? DateTime(1970);
    final available = asInt(j['available']);
    return RoomDay(
      day: DateTime(d.year, d.month, d.day),
      available: available,
      booked: asInt(j['booked']),
      blocked: asInt(j['blocked']),
      // older servers only send "available"
      quantity: j['quantity'] == null ? available : asInt(j['quantity']),
    );
  }
}
