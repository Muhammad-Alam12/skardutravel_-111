import 'package:skardu_travel/core/utils/json.dart';

import '../../domain/entities/offer.dart';

class OfferModel extends Offer {
  const OfferModel({
    required super.id,
    required super.title,
    super.targetType,
    super.targetId,
    super.targetName,
    super.description,
    super.discountPercent,
    super.specialPrice,
    super.image,
    super.validFrom,
    super.validTo,
    super.isActive,
    super.isLive,
  });

  factory OfferModel.fromJson(Map<String, dynamic> j) {
    final active = asBool(j['is_active'], true);
    return OfferModel(
      id: asInt(j['id']),
      targetType: asString(j['target_type'], 'general'),
      targetId: asIntOrNull(j['target_id']),
      targetName: asStringOrNull(j['target_name']),
      title: asString(j['title']),
      description: asStringOrNull(j['description']),
      discountPercent: asDouble(j['discount_percent']),
      specialPrice: asDoubleOrNull(j['special_price']),
      image: asStringOrNull(j['image']),
      validFrom: asDateTime(j['valid_from']),
      validTo: asDateTime(j['valid_to']),
      isActive: active,
      isLive: asBool(j['is_live'], active),
    );
  }

  static List<Offer> listFrom(dynamic v) => asMapList(v).map(OfferModel.fromJson).toList();
}
