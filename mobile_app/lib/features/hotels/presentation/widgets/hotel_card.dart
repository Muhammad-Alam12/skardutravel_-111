import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/app_network_image.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';
import 'package:skardu_travel/features/offers/presentation/widgets/offer_widgets.dart';

import '../../domain/entities/hotel.dart';

class HotelCard extends StatelessWidget {
  const HotelCard(this.hotel, {super.key, this.compact = false});

  final Hotel hotel;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Get.toNamed(Routes.hotelDetail, arguments: hotel),
        child: SizedBox(
          width: compact ? 240 : null,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Stack(children: [
              AppNetworkImage(hotel.cover, height: compact ? 120 : 170, width: double.infinity, radius: 0),
              Positioned(left: 8, top: 8, child: OfferBadge(targetType: 'hotel', targetId: hotel.id)),
            ]),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(hotel.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.titleMedium),
                const SizedBox(height: 2),
                Text([hotel.city ?? '', if (hotel.distanceKm != null) Fmt.km(hotel.distanceKm)].where((s) => s.isNotEmpty).join(' · '),
                    style: t.bodySmall),
                const SizedBox(height: 6),
                Row(children: [
                  if (hotel.ratingCount > 0) RatingStars(rating: hotel.ratingAvg, count: hotel.ratingCount),
                  const Spacer(),
                  if (hotel.fromPrice != null)
                    Text('${Fmt.pkr(hotel.fromPrice!)}/night', style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                ]),
                if (!compact && hotel.hasFreeCancellation)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text('Free cancellation', style: t.bodySmall?.copyWith(color: Colors.green.shade700)),
                  ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
