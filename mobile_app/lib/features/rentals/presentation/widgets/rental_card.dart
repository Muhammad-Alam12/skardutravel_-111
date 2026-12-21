import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/app_network_image.dart';
import 'package:skardu_travel/features/offers/presentation/widgets/offer_widgets.dart';

import '../../domain/entities/rental.dart';

class RentalCard extends StatelessWidget {
  const RentalCard(this.car, {super.key, this.days});

  final RentalCar car;
  final int? days;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = car;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Get.toNamed(Routes.rentalDetail, arguments: c),
        child: Row(children: [
          Stack(children: [
            AppNetworkImage(c.cover, width: 120, height: 120, radius: 0),
            Positioned(left: 6, top: 6, child: OfferBadge(offers: c.offers)),
          ]),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(c.makeModel, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.titleMedium),
                Text([c.type, '${c.seats} seats', if (c.city != null) c.city!].join(' · '), style: t.bodySmall),
                Text(c.driveLabel + (c.fuelIncluded ? ' · fuel incl.' : ''), style: t.bodySmall),
                const SizedBox(height: 6),
                Row(children: [
                  Text('${Fmt.pkr(c.dailyRate)}/${'day'.tr}', style: t.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                  const Spacer(),
                  if (days != null && days! > 1) Text('${Fmt.pkr(c.priceFor(days!))} / $days ${'days'.tr}', style: t.bodySmall),
                ]),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
