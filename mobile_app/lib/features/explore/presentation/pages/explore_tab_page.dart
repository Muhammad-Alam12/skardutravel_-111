import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/app/theme/app_theme.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:skardu_travel/core/widgets/skeleton.dart';
import 'package:skardu_travel/core/widgets/ui_kit.dart';

import '../controllers/explore_controllers.dart';
import '../widgets/destination_card.dart';
import '../widgets/plan_trip_banner.dart';

/// Explore tab: every destination as a big photo card, plus shortcuts to tours, treks and guides.
class ExploreTabPage extends GetView<DestinationsController> {
  const ExploreTabPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text('explore'.tr)),
      body: RefreshIndicator(
        onRefresh: () => ApiCache.forceNetwork(controller.load),
        child: Obx(() {
          final items = controller.items;
          return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
            SizedBox(
              height: 96,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  for (final (key, icon, route) in const [
                    ('tours', Icons.hiking, Routes.tours),
                    ('treks', Icons.terrain_outlined, Routes.treks),
                    ('guides', Icons.menu_book_outlined, Routes.guides),
                    ('events', Icons.celebration_outlined, Routes.events),
                    ('weather', Icons.cloud_outlined, Routes.weather),
                    ('flights', Icons.flight_takeoff, Routes.flights),
                  ])
                    SizedBox(width: 84, child: ToolTile(icon: icon, label: key.tr, onTap: () => Get.toNamed(route))),
                ],
              ),
            ),
            const PlanTripBanner(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
              child: Text('explore_destinations'.tr, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            ),
            if (controller.offline.value)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: StatusPill('offline_basics'.tr, color: AppColors.warning, icon: Icons.cloud_off, dense: true),
              ),
            if (items.isEmpty && controller.loading.value)
              for (var i = 0; i < 3; i++)
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Skeleton(height: 200, radius: AppRadius.xl),
                ),
            for (final d in items)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: LayoutBuilder(
                  builder: (_, c) => DestinationCard(d, width: c.maxWidth, height: 200, hero: false),
                ),
              ),
          ]);
        }),
      ),
    );
  }
}
