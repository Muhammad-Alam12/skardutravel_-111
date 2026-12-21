class Room {
  final int id;
  final String name;
  final int capacity;
  final int quantity;
  final double pricePerNight;
  final double? peakPricePerNight;
  final List<String> photos;
  final int available;
  final double? nightlyTotal;

  const Room({
    required this.id,
    required this.name,
    required this.capacity,
    required this.quantity,
    required this.pricePerNight,
    this.peakPricePerNight,
    this.photos = const [],
    this.available = 0,
    this.nightlyTotal,
  });

  bool get soldOut => available <= 0;

  /// "Only N left" when 3 or fewer rooms of this kind remain.
  String? get scarcityLabel => (available > 0 && available <= 3) ? 'Only $available left' : null;
}

/// A meal plan or extra service a host sells with a stay (priced per stay).
class PricedOption {
  final String name;
  final double price;
  const PricedOption(this.name, this.price);

  Map<String, dynamic> toJson() => {'name': name, 'price': price};
}

class Hotel {
  final int id;
  final String name;
  final String type;
  final String? description;
  final String? address;
  final String? city;
  final double lat;
  final double lng;
  final List<String> amenities;
  final List<String> photos;
  final String? phone;
  final int freeCancellationHours;
  final bool isFeatured;
  final double ratingAvg;
  final int ratingCount;
  final double? fromPrice;
  final double? distanceKm;
  final List<Room> rooms;
  final List<String> badges;
  // extra details
  final String? checkInTime;
  final String? checkOutTime;
  final String? policies;
  final List<PricedOption> mealPlans;
  final List<PricedOption> extraServices;
  final String? whatsapp;
  final String? email;
  final String? website;
  final String approval;

  const Hotel({
    required this.id,
    required this.name,
    this.type = 'hotel',
    this.description,
    this.address,
    this.city,
    this.lat = 0,
    this.lng = 0,
    this.amenities = const [],
    this.photos = const [],
    this.phone,
    this.freeCancellationHours = 0,
    this.isFeatured = false,
    this.ratingAvg = 0,
    this.ratingCount = 0,
    this.fromPrice,
    this.distanceKm,
    this.rooms = const [],
    this.badges = const [],
    this.checkInTime,
    this.checkOutTime,
    this.policies,
    this.mealPlans = const [],
    this.extraServices = const [],
    this.whatsapp,
    this.email,
    this.website,
    this.approval = 'approved',
  });

  String? get cover => photos.isEmpty ? null : photos.first;

  /// Meal plans followed by extra services: everything a guest can add to a booking.
  List<PricedOption> get extras => [...mealPlans, ...extraServices];

  /// `https://wa.me/<digits>` link, or null. A local 03xx number becomes +92 3xx.
  String? get whatsappUrl {
    final raw = whatsapp;
    if (raw == null) return null;
    var digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return null;
    if (digits.startsWith('00')) digits = digits.substring(2);
    if (digits.startsWith('0')) digits = '92${digits.substring(1)}';
    return 'https://wa.me/$digits';
  }

  bool get hasExtraDetails =>
      checkInTime != null || checkOutTime != null || (policies?.isNotEmpty ?? false) || extras.isNotEmpty;
  bool get hasFreeCancellation => freeCancellationHours > 0;
}
