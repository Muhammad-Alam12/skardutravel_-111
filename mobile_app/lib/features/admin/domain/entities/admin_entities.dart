import 'package:skardu_travel/core/utils/json.dart';

/// Numbers on the admin dashboard (GET /admin/dashboard).
class AdminDashboard {
  final Map<String, num> counts;
  final List<MapEntry<String, int>> topSearches;
  const AdminDashboard({this.counts = const {}, this.topSearches = const []});

  num operator [](String key) => counts[key] ?? 0;

  /// Sum of every pending_* counter.
  num get pendingTotal => counts.entries.where((e) => e.key.startsWith('pending_')).fold<num>(0, (a, e) => a + e.value);

  factory AdminDashboard.fromJson(Map<String, dynamic> j) {
    final counts = <String, num>{};
    j.forEach((k, v) {
      if (v is num) counts[k] = v;
    });
    return AdminDashboard(
      counts: counts,
      topSearches: asMapList(j['top_searches']).map((m) => MapEntry(asString(m['query']), asInt(m['count']))).toList(),
    );
  }
}

/// GET /admin/analytics.
class AdminAnalytics {
  final List<({String month, int bookings, double gross})> byMonth;
  /// The last 30 days, oldest first (every day present, zeros included).
  final List<({String day, int bookings, double gross})> byDay;
  final Map<String, int> byType;
  final List<MapEntry<String, int>> topCities;
  const AdminAnalytics({this.byMonth = const [], this.byDay = const [], this.byType = const {}, this.topCities = const []});

  int get totalBookings => byType.values.fold(0, (a, b) => a + b);
  double get totalGross => byMonth.fold(0.0, (a, m) => a + m.gross);

  factory AdminAnalytics.fromJson(Map<String, dynamic> j) => AdminAnalytics(
        byMonth: asMapList(j['by_month'])
            .map((m) => (month: asString(m['month']), bookings: asInt(m['bookings']), gross: asDouble(m['gross'])))
            .toList(),
        byDay: asMapList(j['by_day'])
            .map((m) => (day: asString(m['day']), bookings: asInt(m['bookings']), gross: asDouble(m['gross'])))
            .toList(),
        byType: asMap(j['by_type']).map((k, v) => MapEntry(k, asInt(v))),
        topCities: (j['top_cities'] is List ? j['top_cities'] as List : const [])
            .whereType<List>()
            .where((e) => e.length >= 2)
            .map((e) => MapEntry(e[0].toString(), asInt(e[1])))
            .toList(),
      );
}

/// Any row the admin manages: hotel, vehicle, tour, place, route, offer, room, road report, post or user.
/// Keeps the raw JSON so the right edit form can be opened with the full object.
class AdminItem {
  final String kind;
  final int id;
  final String title;
  final String subtitle;
  final String? status;
  final String? image;
  final Map<String, dynamic> raw;

  const AdminItem({
    required this.kind,
    required this.id,
    required this.title,
    this.subtitle = '',
    this.status,
    this.image,
    this.raw = const {},
  });

  factory AdminItem.fromJson(String kind, Map<String, dynamic> j) {
    String pick(List<String> keys) {
      for (final k in keys) {
        final v = j[k];
        if (v != null && v.toString().isNotEmpty) return v.toString();
      }
      return '';
    }

    final photos = asStringList(j['photos']);
    final title = switch (kind) {
      'routes' => '${pick(['from_name'])} → ${pick(['to_name'])}',
      'users' => pick(['full_name']),
      'roads' => pick(['road_name']),
      'posts' => pick(['body']),
      _ => pick(['name', 'title', 'make_model', 'code']),
    };
    final subtitle = switch (kind) {
      'hotels' => [pick(['type']), pick(['city'])].where((s) => s.isNotEmpty).join(' · '),
      'vehicles' => [pick(['type']), pick(['plate_number']), if (j['rent_per_day'] != null) 'Rs ${asDouble(j['rent_per_day']).round()}/day']
          .where((s) => s.isNotEmpty)
          .join(' · '),
      'tours' => '${pick(['kind'])} · Rs ${asDouble(j['price_per_person']).round()}/person',
      'places' => [pick(['category']), pick(['address'])].where((s) => s.isNotEmpty).join(' · '),
      'routes' => 'Rs ${asDouble(j['fare']).round()}',
      'offers' => [pick(['target_type']), if (asDouble(j['discount_percent']) > 0) '-${asDouble(j['discount_percent']).round()}%'].join(' · '),
      'rooms' => 'hotel #${pick(['hotel_id'])} · Rs ${asDouble(j['price_per_night']).round()}/night · x${pick(['quantity'])}',
      'users' => [pick(['role']), pick(['email', 'phone'])].where((s) => s.isNotEmpty).join(' · '),
      'roads' => [pick(['status']), pick(['note'])].where((s) => s.isNotEmpty).join(' · '),
      _ => pick(['description', 'category']),
    };
    String? status = asStringOrNull(j['approval']);
    if (kind == 'users') status = asBool(j['is_active'], true) ? asStringOrNull(j['verification']) : 'blocked';
    if (kind == 'offers') status = asBool(j['is_active'], true) ? 'active' : 'off';
    return AdminItem(
      kind: kind,
      id: asInt(j['id']),
      title: title.isEmpty ? '#${asInt(j['id'])}' : title,
      subtitle: subtitle,
      status: status,
      image: photos.isEmpty ? asStringOrNull(j['image']) : photos.first,
      raw: j,
    );
  }
}

/// Promo code row (GET /admin/promo).
class PromoCodeInfo {
  final int id;
  final String code;
  final double percentOff;
  final double? maxDiscount;
  final DateTime? validUntil;
  final bool isActive;
  const PromoCodeInfo({required this.id, required this.code, this.percentOff = 0, this.maxDiscount, this.validUntil, this.isActive = true});

  factory PromoCodeInfo.fromJson(Map<String, dynamic> j) => PromoCodeInfo(
        id: asInt(j['id']),
        code: asString(j['code']),
        percentOff: asDouble(j['percent_off']),
        maxDiscount: asDoubleOrNull(j['max_discount']),
        validUntil: asDateTime(j['valid_until']),
        isActive: asBool(j['is_active'], true),
      );
}

class AdminKinds {
  AdminKinds._();
  static const approvals = ['hotels', 'vehicles', 'tours', 'places', 'roads', 'posts'];
  static const managed = ['hotels', 'vehicles', 'tours', 'places', 'routes', 'offers', 'rooms'];
  static const roles = ['user', 'host', 'driver', 'guide', 'support', 'admin'];
}

/// An SOS alert from a traveler (GET /admin/sos).
class SosAlertInfo {
  final int id;
  final int userId;
  final String userName;
  final String? phone;
  final String? emergencyContact;
  final double lat;
  final double lng;
  final String? message;
  final String status; // open | handled
  final DateTime? createdAt;
  const SosAlertInfo({
    required this.id,
    required this.userId,
    required this.userName,
    required this.lat,
    required this.lng,
    this.phone,
    this.emergencyContact,
    this.message,
    this.status = 'open',
    this.createdAt,
  });

  bool get isOpen => status == 'open';

  factory SosAlertInfo.fromJson(Map<String, dynamic> j) => SosAlertInfo(
        id: asInt(j['id']),
        userId: asInt(j['user_id']),
        userName: asString(j['user_name'], 'Traveler'),
        phone: asStringOrNull(j['phone']),
        emergencyContact: asStringOrNull(j['emergency_contact']),
        lat: asDouble(j['lat']),
        lng: asDouble(j['lng']),
        message: asStringOrNull(j['message']),
        status: asString(j['status'], 'open'),
        createdAt: asDateTime(j['created_at']),
      );
}

/// A booking dispute (GET /admin/disputes).
class DisputeInfo {
  final int id;
  final int bookingId;
  final int raisedById;
  final String reason;
  final String status; // open | resolved | refunded
  final String? resolution;
  final DateTime? createdAt;
  // admin list only
  final String? bookingCode;
  final String? raisedByName;
  final double? bookingAmount;
  const DisputeInfo({
    required this.id,
    required this.bookingId,
    required this.raisedById,
    required this.reason,
    this.status = 'open',
    this.resolution,
    this.createdAt,
    this.bookingCode,
    this.raisedByName,
    this.bookingAmount,
  });

  bool get isOpen => status == 'open';

  factory DisputeInfo.fromJson(Map<String, dynamic> j) => DisputeInfo(
        id: asInt(j['id']),
        bookingId: asInt(j['booking_id']),
        raisedById: asInt(j['raised_by_id']),
        reason: asString(j['reason']),
        status: asString(j['status'], 'open'),
        resolution: asStringOrNull(j['resolution']),
        createdAt: asDateTime(j['created_at']),
        bookingCode: asStringOrNull(j['booking_code']),
        raisedByName: asStringOrNull(j['raised_by_name']),
        bookingAmount: asDoubleOrNull(j['booking_amount']),
      );
}

/// What the app owes one partner for completed bookings (GET /admin/reports/payouts).
class PayoutRow {
  final int partnerId;
  final String name;
  final String? payoutAccount;
  final int bookings;
  final double gross;
  final double commission;
  final double net;
  const PayoutRow({
    required this.partnerId,
    required this.name,
    this.payoutAccount,
    this.bookings = 0,
    this.gross = 0,
    this.commission = 0,
    this.net = 0,
  });

  factory PayoutRow.fromJson(Map<String, dynamic> j) => PayoutRow(
        partnerId: asInt(j['partner_id']),
        name: asString(j['name']),
        payoutAccount: asStringOrNull(j['payout_account']),
        bookings: asInt(j['bookings']),
        gross: asDouble(j['gross']),
        commission: asDouble(j['commission']),
        net: asDouble(j['net']),
      );
}
