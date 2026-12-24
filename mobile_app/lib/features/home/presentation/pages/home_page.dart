import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/app_network_image.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';
import 'package:skardu_travel/core/widgets/skeleton.dart';
import 'package:skardu_travel/core/widgets/ui_kit.dart';
import 'package:skardu_travel/app/theme/app_theme.dart';
import 'package:skardu_travel/features/auth/presentation/controllers/session_controller.dart';
import 'package:skardu_travel/features/hotels/presentation/widgets/hotel_card.dart';
import 'package:skardu_travel/features/offers/presentation/widgets/offer_widgets.dart';
import 'package:skardu_travel/features/places/domain/entities/place.dart';

import 'package:skardu_travel/features/explore/presentation/controllers/explore_controllers.dart';
import 'package:skardu_travel/features/explore/presentation/widgets/destination_card.dart';
import 'package:skardu_travel/features/explore/presentation/widgets/flight_status_card.dart';
import 'package:skardu_travel/features/explore/presentation/widgets/plan_trip_banner.dart';

import '../controllers/home_controller.dart';
import '../controllers/shell_controller.dart';
import '../widgets/tool_grid.dart';

class HomePage extends GetView<HomeController> {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = Get.find<SessionController>();
    final bg = Theme.of(context).scaffoldBackgroundColor;
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => ApiCache.forceNetwork(() async {
          await controller.load();
          if (Get.isRegistered<DestinationsController>()) await Get.find<DestinationsController>().load();
          if (Get.isRegistered<FlightsController>()) await Get.find<FlightsController>().load();
        }),
        child: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
          _HomeHeader(session: session),
          // white sheet that overlaps the blue header
          Transform.translate(
            offset: const Offset(0, -24),
            child: Container(
              decoration: BoxDecoration(color: bg, borderRadius: AppRadius.sheet),
              padding: const EdgeInsets.only(top: 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const PlanTripBanner(),
                const SizedBox(height: 16),
                const DestinationStrip(),
                const _OfflineDestinationsNote(),
                const FlightStatusCard(),
                Obx(() => _RoadBanner(problems: controller.roadProblems.length, loaded: controller.roads.isNotEmpty)),
                const SizedBox(height: 16),
                const ToolGrid(items: ToolGrid.primary),
                Align(
                  alignment: Alignment.center,
                  child: TextButton.icon(
                    onPressed: ToolGrid.showAll,
                    icon: const Icon(Icons.apps_rounded, size: 18),
                    label: Text('all_tools'.tr),
                  ),
                ),
                const OffersStrip(),
                SectionHeader('featured_hotels'.tr, action: 'see_all'.tr, onAction: () => Get.toNamed(Routes.hotels)),
                Obx(() {
                  if (controller.loading.value && controller.featured.isEmpty) return const _CardsSkeleton(height: 230, width: 200);
                  if (controller.featured.isEmpty) {
                    return EmptyView(
                      message: controller.error.value ?? 'nothing_here'.tr,
                      icon: Icons.hotel_outlined,
                      actionLabel: controller.error.value == null ? null : 'retry'.tr,
                      onAction: controller.error.value == null ? null : controller.load,
                    );
                  }
                  return SizedBox(
                    height: 230,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      itemCount: controller.featured.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (_, i) => HotelCard(controller.featured[i], compact: true),
                    ),
                  );
                }),
                SectionHeader('nearby_places'.tr, action: 'map'.tr,
                    onAction: () => Get.find<ShellController>().go(ShellController.mapTab)),
                Obx(() {
                  if (controller.nearby.isEmpty) {
                    return controller.loading.value
                        ? const _CardsSkeleton(height: 170, width: 160)
                        : EmptyView(message: 'nothing_here'.tr, icon: Icons.place_outlined);
                  }
                  return SizedBox(
                    height: 170,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      itemCount: controller.nearby.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (_, i) => _PlaceCard(controller.nearby[i]),
                    ),
                  );
                }),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Shown under the destination strip while it holds the bundled offline list.
class _OfflineDestinationsNote extends StatelessWidget {
  const _OfflineDestinationsNote();

  @override
  Widget build(BuildContext context) {
    final c = Get.find<DestinationsController>();
    return Obx(() => c.offline.value
        ? Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
            child: Row(children: [
              Icon(Icons.cloud_off, size: 14, color: Theme.of(context).colorScheme.outline),
              const SizedBox(width: 6),
              Expanded(child: Text('offline_basics'.tr, style: Theme.of(context).textTheme.bodySmall)),
            ]),
          )
        : const SizedBox.shrink());
  }
}

/// Horizontal row of grey placeholders while cards load.
class _CardsSkeleton extends StatelessWidget {
  const _CardsSkeleton({required this.height, required this.width});
  final double height;
  final double width;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          itemCount: 3,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, __) => Skeleton(width: width, height: height, radius: AppRadius.lg),
        ),
      );
}

class _RoadBanner extends StatelessWidget {
  const _RoadBanner({required this.problems, required this.loaded});
  final int problems;
  final bool loaded;

  @override
  Widget build(BuildContext context) {
    if (!loaded) return const SizedBox.shrink();
    final ok = problems == 0;
    final color = ok ? Colors.green : Colors.orange;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Material(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        child: ListTile(
          leading: Icon(ok ? Icons.check_circle_outline : Icons.warning_amber_rounded, color: color.shade800),
          title: Text(ok ? 'all_roads_open'.tr : '$problems ${'roads_with_issues'.tr}'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Get.toNamed(Routes.roads),
        ),
      ),
    );
  }
}

class _PlaceCard extends StatelessWidget {
  const _PlaceCard(this.place);
  final Place place;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SizedBox(
      width: 160,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Get.toNamed(Routes.placeDetail, arguments: place),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            AppNetworkImage(place.cover, height: 100, width: double.infinity, radius: 0),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(place.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.titleSmall),
                Text(
                  [place.category.replaceAll('_', ' '), if (place.distanceKm != null) Fmt.km(place.distanceKm)].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.bodySmall,
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Blue gradient header: "Salaam, name", notifications and the "Where to in Skardu?" search bar.
class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.session});
  final SessionController session;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return GradientHeader(
      rounded: false,
      padding: const EdgeInsets.fromLTRB(20, 16, 12, 48),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Obx(() {
              final name = session.user.value?.fullName.split(' ').first;
              return Text(
                name == null || name.isEmpty ? 'salaam_guest'.tr : '${'salaam'.tr}, $name',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
              );
            }),
          ),
          IconButton(
            tooltip: 'notifications'.tr,
            onPressed: () => Get.toNamed(Routes.notifications),
            icon: const Icon(Icons.notifications_outlined, color: Colors.white),
          ),
        ]),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: Material(
            color: Colors.white.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              onTap: () => Get.toNamed(Routes.search),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                child: Row(children: [
                  const Icon(Icons.search, color: Colors.black54),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('where_to'.tr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodyLarge?.copyWith(color: Colors.black54)),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}
