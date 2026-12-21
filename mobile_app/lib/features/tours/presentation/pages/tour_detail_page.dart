import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/app_network_image.dart';
import 'package:skardu_travel/core/widgets/badge_chips.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';
import 'package:skardu_travel/features/feedback/presentation/widgets/favorite_button.dart';
import 'package:skardu_travel/features/feedback/presentation/widgets/reviews_section.dart';
import 'package:skardu_travel/features/offers/presentation/widgets/offer_widgets.dart';

import '../controllers/tour_detail_controller.dart';

class TourDetailPage extends GetView<TourDetailController> {
  const TourDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Obx(() {
      final tour = controller.tour.value;
      if (tour == null) {
        return Scaffold(
          appBar: AppBar(),
          body: controller.error.value != null ? ErrorView(message: controller.error.value!, onRetry: controller.load) : const LoadingView(),
        );
      }
      return Scaffold(
        appBar: AppBar(title: Text(tour.title), actions: [FavoriteButton(itemType: 'tour', itemId: tour.id)]),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          AppNetworkImage(tour.cover, height: 200, width: double.infinity),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: Text(tour.title, style: t.headlineSmall)),
            OfferBadge(targetType: 'tour', targetId: tour.id),
          ]),
          Text('${tour.days} day(s) · up to ${tour.maxGroup} people · ${tour.kind.replaceAll('_', ' ')}'),
          if (tour.guideName != null) Text('Guide: ${tour.guideName}'),
          if (tour.languages.isNotEmpty) Text('Languages: ${tour.languages.join(', ')}'),
          const SizedBox(height: 6),
          if (tour.ratingCount > 0) RatingStars(rating: tour.ratingAvg, count: tour.ratingCount),
          BadgeChips(tour.badges),
          if (tour.description != null) ...[const SizedBox(height: 12), Text(tour.description!)],
          const SizedBox(height: 16),
          ReviewsSection(targetType: 'tour', targetId: tour.id),
        ]),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Text('${Fmt.pkr(tour.pricePerPerson)}\nper person', style: t.titleMedium),
              const Spacer(),
              FilledButton(onPressed: controller.book, child: const Text('Book tour')),
            ]),
          ),
        ),
      );
    });
  }
}
