/// A deal published by a partner (on their hotel / vehicle / tour) or by the admin (general).
class Offer {
  final int id;
  final String targetType; // hotel | vehicle | tour | general
  final int? targetId;
  final String? targetName;
  final String title;
  final String? description;
  final double discountPercent;
  final double? specialPrice;
  final String? image;
  final DateTime? validFrom;
  final DateTime? validTo;
  final bool isActive;
  final bool isLive;

  const Offer({
    required this.id,
    required this.title,
    this.targetType = 'general',
    this.targetId,
    this.targetName,
    this.description,
    this.discountPercent = 0,
    this.specialPrice,
    this.image,
    this.validFrom,
    this.validTo,
    this.isActive = true,
    this.isLive = true,
  });

  bool get isGeneral => targetType == 'general';

  /// Short text for a badge: "-20%", "Rs 30,000" or "Deal".
  String badgeLabel(String Function(num) money) {
    if (discountPercent > 0) return '-${discountPercent.toStringAsFixed(discountPercent % 1 == 0 ? 0 : 1)}%';
    if (specialPrice != null && specialPrice! > 0) return money(specialPrice!);
    return 'Deal';
  }

  /// Best live offer of a list: highest discount, then any special price.
  static Offer? best(Iterable<Offer> offers) {
    Offer? out;
    for (final o in offers.where((o) => o.isLive)) {
      if (out == null || o.discountPercent > out.discountPercent) out = o;
    }
    return out;
  }
}

/// What a partner fills in to create or edit an offer.
class OfferInput {
  final String targetType;
  final int? targetId;
  final String title;
  final String? description;
  final double discountPercent;
  final double? specialPrice;
  final String? image;
  final DateTime? validFrom;
  final DateTime? validTo;
  final bool isActive;

  const OfferInput({
    required this.targetType,
    required this.title,
    this.targetId,
    this.description,
    this.discountPercent = 0,
    this.specialPrice,
    this.image,
    this.validFrom,
    this.validTo,
    this.isActive = true,
  });

  static const targetTypes = ['hotel', 'vehicle', 'tour', 'general'];

  String? validate({bool isAdmin = false}) {
    if (title.trim().length < 2) return 'Give the offer a title';
    if (!targetTypes.contains(targetType)) return 'Choose what the offer is for';
    if (targetType == 'general' && !isAdmin) return 'Only the admin can post app-wide offers';
    if (targetType != 'general' && targetId == null) return 'Choose the listing for this offer';
    if (discountPercent < 0 || discountPercent > 90) return 'Discount must be between 0 and 90%';
    if (discountPercent == 0 && (specialPrice == null || specialPrice! <= 0)) {
      return 'Give a discount % or a special price';
    }
    if (validFrom != null && validTo != null && validTo!.isBefore(validFrom!)) return 'End date is before start date';
    return null;
  }

  static String _d(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Body for POST /offers. PATCH ignores target fields.
  Map<String, dynamic> toJson() => {
        'target_type': targetType,
        'target_id': targetType == 'general' ? null : targetId,
        'title': title.trim(),
        'description': (description ?? '').trim().isEmpty ? null : description!.trim(),
        'discount_percent': discountPercent,
        'special_price': specialPrice,
        'image': image,
        'valid_from': validFrom == null ? null : _d(validFrom!),
        'valid_to': validTo == null ? null : _d(validTo!),
        'is_active': isActive,
      };
}

/// A listing an offer can be attached to (one of the partner's hotels, vehicles or tours).
class OfferTarget {
  final String type;
  final int id;
  final String name;
  const OfferTarget(this.type, this.id, this.name);
}
