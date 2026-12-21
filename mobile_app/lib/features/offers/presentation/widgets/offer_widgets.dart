import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/app_network_image.dart';

import '../../domain/entities/offer.dart';
import '../controllers/offers_store.dart';

/// Opens what the offer is for (hotel, rental car, tour) or the Offers page for general deals.
void openOffer(Offer o) {
  final id = o.targetId;
  if (id == null || o.isGeneral) {
    Get.toNamed(Routes.offers);
  } else if (o.targetType == 'hotel') {
    Get.toNamed(Routes.hotelDetail, arguments: id);
  } else if (o.targetType == 'vehicle') {
    Get.toNamed(Routes.rentalDetail, arguments: id);
  } else if (o.targetType == 'tour') {
    Get.toNamed(Routes.tourDetail, arguments: id);
  }
}

/// Small red "-20%" chip. Give [offers] directly, or a target to look it up in [OffersStore].
class OfferBadge extends StatelessWidget {
  const OfferBadge({super.key, this.targetType, this.targetId, this.offers});

  final String? targetType;
  final int? targetId;
  final List<Offer>? offers;

  static Widget chip(Offer o) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: Colors.red.shade600, borderRadius: BorderRadius.circular(12)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.local_offer, size: 12, color: Colors.white),
          const SizedBox(width: 3),
          Text(o.badgeLabel(Fmt.pkr), style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final given = offers;
    if (given != null) {
      final b = Offer.best(given);
      return b == null ? const SizedBox.shrink() : chip(b);
    }
    if (targetType == null || targetId == null || !Get.isRegistered<OffersStore>()) return const SizedBox.shrink();
    final store = Get.find<OffersStore>();
    return Obx(() {
      final b = store.bestFor(targetType!, targetId!);
      return b == null ? const SizedBox.shrink() : chip(b);
    });
  }
}

/// Card for one offer (used in lists and the home strip).
class OfferCard extends StatelessWidget {
  const OfferCard(this.offer, {super.key, this.width, this.trailing});

  final Offer offer;
  final double? width;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final o = offer;
    final valid = [
      if (o.validFrom != null) Fmt.date(o.validFrom),
      if (o.validTo != null) Fmt.date(o.validTo),
    ].join(' → ');
    return SizedBox(
      width: width,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => openOffer(o),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Stack(children: [
              AppNetworkImage(o.image, height: width == null ? 140 : 90, width: double.infinity, radius: 0),
              Positioned(left: 8, top: 8, child: OfferBadge.chip(o)),
            ]),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(o.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.titleSmall)),
                  if (trailing != null) trailing!,
                ]),
                Text(
                  [o.targetName ?? (o.isGeneral ? 'all_bookings'.tr : o.targetType), if (valid.isNotEmpty) valid].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.bodySmall,
                ),
                if (width == null && o.description != null && o.description!.isNotEmpty)
                  Padding(padding: const EdgeInsets.only(top: 4), child: Text(o.description!, maxLines: 3, overflow: TextOverflow.ellipsis)),
                if (o.specialPrice != null && o.specialPrice! > 0 && o.discountPercent > 0)
                  Text('${'special_price'.tr}: ${Fmt.pkr(o.specialPrice!)}', style: t.bodySmall?.copyWith(fontWeight: FontWeight.w700)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Horizontal strip of live offers on Home. Hidden when there are none.
class OffersStrip extends StatelessWidget {
  const OffersStrip({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<OffersStore>()) return const SizedBox.shrink();
    final store = Get.find<OffersStore>();
    return Obx(() {
      final list = store.offers.where((o) => o.isLive).toList();
      if (list.isEmpty) return const SizedBox.shrink();
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 8, 8),
          child: Row(children: [
            Expanded(child: Text('offers'.tr, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
            TextButton(onPressed: () => Get.toNamed(Routes.offers), child: Text('see_all'.tr)),
          ]),
        ),
        SizedBox(
          height: 180,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) => OfferCard(list[i], width: 220),
          ),
        ),
      ]);
    });
  }
}
