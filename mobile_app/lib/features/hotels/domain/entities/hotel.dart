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
  });

  String? get cover => photos.isEmpty ? null : photos.first;
  bool get hasFreeCancellation => freeCancellationHours > 0;
}
