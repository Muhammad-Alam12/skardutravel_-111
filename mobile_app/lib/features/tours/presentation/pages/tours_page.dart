import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/app_network_image.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../../domain/entities/tour.dart';
import '../controllers/tours_controller.dart';
import '../widgets/altitude_warning.dart';

class ToursPage extends GetView<ToursController> {
  const ToursPage({super.key});

  void _trekSheet(Trek t) {
    Get.bottomSheet(
      Container(
        color: Get.theme.colorScheme.surface,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(t.name, style: Get.textTheme.titleLarge),
              const SizedBox(height: 6),
              Text([
                t.difficulty,
                '${t.days} day(s)',
                if (t.maxAltitudeM != null) 'max ${t.maxAltitudeM} m',
                if (t.distanceKm != null) Fmt.km(t.distanceKm),
              ].join(' · ')),
              if (t.altitudeRisk) ...[const SizedBox(height: 8), AltitudeWarningCard(altitudeM: t.maxAltitudeM!)],
              if (t.description != null) ...[const SizedBox(height: 8), Text(t.description!)],
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () {
                  Get.back();
                  controller.filterByTrek(t);
                },
                child: const Text('Show guided tours for this trek'),
              ),
            ]),
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text('tours'.tr),
          bottom: const TabBar(tabs: [Tab(text: 'Guided tours'), Tab(text: 'Treks')]),
        ),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: TextField(
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search tours and treks'),
              onSubmitted: controller.search,
            ),
          ),
          Obx(() => SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Row(children: [
                  if (controller.trekFilter.value != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: InputChip(
                        label: Text(controller.trekFilter.value!.name),
                        onDeleted: () => controller.filterByTrek(null),
                      ),
                    ),
                  for (final k in ToursController.kinds)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: FilterChip(
                        label: Text(k.replaceAll('_', ' ')),
                        selected: controller.kind.value == k,
                        onSelected: (v) => controller.setKind(v ? k : null),
                      ),
                    ),
                ]),
              )),
          Expanded(
            child: Obx(() {
              if (controller.loading.value && controller.tours.isEmpty && controller.treks.isEmpty) return const LoadingView();
              return TabBarView(children: [
                controller.tours.isEmpty
                    ? (controller.error.value != null
                        ? ErrorView(message: controller.error.value!, onRetry: controller.load)
                        : const EmptyView(message: 'No tours found', icon: Icons.tour_outlined))
                    : RefreshIndicator(
                        onRefresh: () => ApiCache.forceNetwork(controller.load),
                        child: ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(12),
                          itemCount: controller.tours.length,
                          itemBuilder: (_, i) => TourCard(controller.tours[i]),
                        ),
                      ),
                controller.treks.isEmpty
                    ? const EmptyView(message: 'No treks found', icon: Icons.hiking)
                    : RefreshIndicator(
                        onRefresh: () => ApiCache.forceNetwork(controller.load),
                        child: ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(12),
                          itemCount: controller.treks.length,
                          itemBuilder: (_, i) {
                            final t = controller.treks[i];
                            return Card(
                              child: ListTile(
                                leading: AppNetworkImage(t.cover, width: 56, height: 56),
                                title: Text(t.name),
                                subtitle: Text(
                                    '${t.difficulty} · ${t.days} day(s)${t.maxAltitudeM != null ? ' · ${t.maxAltitudeM} m' : ''}'),
                                trailing: t.altitudeRisk ? const Icon(Icons.warning_amber_rounded, color: Colors.orange) : null,
                                onTap: () => _trekSheet(t),
                              ),
                            );
                          },
                        ),
                      ),
              ]);
            }),
          ),
        ]),
      ),
    );
  }
}

class TourCard extends StatelessWidget {
  const TourCard(this.tour, {super.key});
  final Tour tour;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Get.toNamed(Routes.tourDetail, arguments: tour),
        child: Row(children: [
          AppNetworkImage(tour.cover, width: 110, height: 110, radius: 0),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tour.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: t.titleSmall),
                Text('${tour.days} day(s) · ${tour.kind.replaceAll('_', ' ')}', style: t.bodySmall),
                if (tour.guideName != null) Text('Guide: ${tour.guideName}', style: t.bodySmall),
                const SizedBox(height: 4),
                Row(children: [
                  if (tour.ratingCount > 0) RatingStars(rating: tour.ratingAvg, count: tour.ratingCount),
                  const Spacer(),
                  Text('${Fmt.pkr(tour.pricePerPerson)}/person', style: t.titleSmall),
                ]),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
