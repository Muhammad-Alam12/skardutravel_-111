import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/app_network_image.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';
import 'package:skardu_travel/features/feedback/presentation/widgets/favorite_button.dart';
import 'package:skardu_travel/features/tours/presentation/pages/tours_page.dart';
import 'package:skardu_travel/features/tours/presentation/widgets/altitude_warning.dart';

import '../controllers/treks_controller.dart';
import '../widgets/weather_summary.dart';

class TrekDetailPage extends GetView<TrekDetailController> {
  const TrekDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    final txt = Theme.of(context).textTheme;
    return Obx(() {
      final t = controller.trek.value;
      if (t == null) {
        return Scaffold(
          appBar: AppBar(),
          body: controller.error.value != null ? ErrorView(message: controller.error.value!, onRetry: controller.load) : const LoadingView(),
        );
      }
      return Scaffold(
        body: CustomScrollView(slivers: [
          SliverAppBar(
            expandedHeight: 220,
            pinned: true,
            actions: [FavoriteButton(itemType: 'trek', itemId: t.id)],
            flexibleSpace: FlexibleSpaceBar(background: AppNetworkImage(t.cover, radius: 0)),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Text(t.name, style: txt.headlineSmall),
                const SizedBox(height: 6),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  Chip(avatar: const Icon(Icons.trending_up, size: 16), label: Text(t.difficulty)),
                  Chip(avatar: const Icon(Icons.schedule, size: 16), label: Text('${t.days} day(s)')),
                  if (t.maxAltitudeM != null) Chip(avatar: const Icon(Icons.landscape, size: 16), label: Text('${t.maxAltitudeM} m')),
                  if (t.distanceKm != null) Chip(avatar: const Icon(Icons.straighten, size: 16), label: Text(Fmt.km(t.distanceKm))),
                  if (t.bestSeason != null) Chip(avatar: const Icon(Icons.wb_sunny_outlined, size: 16), label: Text(t.bestSeason!)),
                ]),
                if (t.altitudeRisk) AltitudeWarningCard(altitudeM: t.maxAltitudeM!),
                if (t.description != null) ...[const SizedBox(height: 8), Text(t.description!)],
                const SizedBox(height: 12),
                Obx(() => controller.weather.value == null ? const SizedBox.shrink() : WeatherSummary(controller.weather.value!)),
                const SizedBox(height: 12),
                Text('Guided tours for this trek', style: txt.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Obx(() => controller.tours.isEmpty
                    ? const Text('No guided tours listed yet. Check the Tours section or ask a local guide.')
                    : Column(children: controller.tours.map(TourCard.new).toList())),
              ]),
            ),
          ),
        ]),
      );
    });
  }
}
