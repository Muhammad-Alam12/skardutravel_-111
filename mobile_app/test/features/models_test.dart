import 'package:flutter_test/flutter_test.dart';
import 'package:skardu_travel/features/auth/data/models/user_model.dart';
import 'package:skardu_travel/features/bookings/data/models/booking_model.dart';
import 'package:skardu_travel/features/extras/data/models/extras_models.dart';
import 'package:skardu_travel/features/hotels/data/models/hotel_model.dart';
import 'package:skardu_travel/features/partner/data/datasources/partner_remote_data_source.dart';
import 'package:skardu_travel/features/planner/data/models/planner_models.dart';

void main() {
  test('HotelModel.fromJson parses rooms, badges and tolerates numbers as strings', () {
    final h = HotelModel.fromJson({
      'id': 7,
      'name': 'Shangrila View',
      'type': 'resort',
      'city': 'Skardu',
      'lat': '35.42',
      'lng': 75.45,
      'amenities': ['wifi', 'heating'],
      'photos': ['/uploads/a.jpg'],
      'free_cancellation_hours': 24,
      'is_featured': true,
      'rating_avg': 4.6,
      'rating_count': 12,
      'from_price': 9000,
      'badges': ['verified', 'superhost'],
      'rooms': [
        {'id': 1, 'name': 'Deluxe', 'capacity': 2, 'quantity': 4, 'price_per_night': 9000, 'available': 2},
      ],
    });
    expect(h.id, 7);
    expect(h.lat, 35.42);
    expect(h.isFeatured, isTrue);
    expect(h.hasFreeCancellation, isTrue);
    expect(h.cover, '/uploads/a.jpg');
    expect(h.badges, contains('superhost'));
    expect(h.rooms.single.scarcityLabel, 'Only 2 left');
    expect(h.rooms.single.soldOut, isFalse);
    // round trip
    expect(HotelModel.fromJson(h.toJson()).rooms.single.pricePerNight, 9000);
  });

  test('BookingModel.fromJson computes payable and flags', () {
    final b = BookingModel.fromJson({
      'id': 3,
      'code': 'SKD-ABC123',
      'type': 'hotel',
      'status': 'confirmed',
      'check_in': '2026-07-01',
      'check_out': '2026-07-03',
      'guests': 2,
      'amount': 18000,
      'discount': 1800,
      'payment_method': 'jazzcash_manual',
      'payment_status': 'unpaid',
    });
    expect(b.code, 'SKD-ABC123');
    expect(b.payable, 16200);
    expect(b.canCancel, isTrue);
    expect(b.isActive, isTrue);
    expect(b.needsPaymentProof, isTrue);
    expect(b.checkIn, DateTime(2026, 7, 1));
  });

  test('UserModel.fromJson + role helpers', () {
    final u = UserModel.fromJson({
      'id': 1,
      'full_name': 'Ali Hassan',
      'role': 'host',
      'verification': 'approved',
      'email': 'ali@example.com',
      'badges': ['verified'],
      'loyalty_points': 40,
    });
    expect(u.isHost, isTrue);
    expect(u.isPartner, isTrue);
    expect(u.isVerified, isTrue);
    expect(u.initials, 'AH');
    expect(UserModel.fromJson(u.toJson()).email, 'ali@example.com');
  });

  test('Weather mapper detects snow alerts', () {
    final w = ExtrasMapper.weather({
      'current': {'temperature_c': -3, 'wind_kmh': 20, 'description': 'Snow'},
      'daily': [
        {'date': '2026-01-10', 'max_c': 0, 'min_c': -9, 'snow_cm': 12},
      ],
      'alerts': [],
    });
    expect(w.current.temperatureC, -3);
    expect(w.hasSnowAlert, isTrue);
  });

  test('Planner mapper groups items by day and names payers', () {
    final t = PlannerMapper.trip({
      'id': 1,
      'owner_id': 5,
      'title': 'Family trip',
      'items': [
        {'id': 2, 'day': 2, 'title': 'Deosai'},
        {'id': 1, 'day': 1, 'title': 'Shangrila'},
      ],
      'members': [
        {'user_id': 5, 'name': 'Sara'},
      ],
      'expenses': [
        {'id': 1, 'title': 'Jeep', 'amount': 12000, 'paid_by_user_id': 5},
      ],
    });
    expect(t.byDay.keys.toList(), [1, 2]);
    expect(t.totalSpent, 12000);
    expect(t.memberName(5), 'Sara');
    expect(t.memberName(9), 'Member #9');
  });

  test('Earnings parsing', () {
    final e = PartnerRemoteDataSource.earningsFromJson({
      'total_bookings': 2,
      'gross': 20000,
      'commission': 2000,
      'net': 18000,
      'by_month': [
        {'month': '2026-06', 'net': 18000},
      ],
    });
    expect(e.net, 18000);
    expect(e.byMonth.single.month, '2026-06');
  });
}
