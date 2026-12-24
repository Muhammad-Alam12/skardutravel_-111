import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/app/theme/app_theme.dart';
import 'package:skardu_travel/core/widgets/skeleton.dart';
import 'package:skardu_travel/core/widgets/app_network_image.dart';

import '../../domain/entities/explore_entities.dart';
import '../controllers/explore_controllers.dart';

/// Photo card with a dark gradient, the region's name, tagline and a season chip.
class DestinationCard extends StatelessWidget {
  const DestinationCard(this.d, {super.key, this.width = 260, this.height = 200, this.hero = true});
  final Destination d;

  /// Off when another card of the same destination is on screen (two heroes may not share a tag).
  final bool hero;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SizedBox(
      width: width,
      height: height,
      child: Card(
        clipBehavior: Clip.antiAlias,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: InkWell(
          onTap: () => Get.toNamed(Routes.destination, arguments: d),
          child: Stack(fit: StackFit.expand, children: [
            hero ? Hero(tag: 'dest_${d.slug}', child: AppNetworkImage(d.cover, radius: 0)) : AppNetworkImage(d.cover, radius: 0),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xCC000000)],
                  stops: [0.35, 1],
                ),
              ),
            ),
            Positioned(
              top: 10,
              left: 10,
              child: SeasonChip(inSeason: d.inSeason, label: d.seasonLabel),
            ),
            Positioned(
              left: 14,
              right: 14,
              bottom: 12,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(d.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(d.tagline,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.bodySmall?.copyWith(color: Colors.white.withValues(alpha: 0.9))),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class SeasonChip extends StatelessWidget {
  const SeasonChip({super.key, required this.inSeason, required this.label});
  final bool inSeason;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: (inSeason ? const Color(0xFF2E7D32) : const Color(0xFF6D4C41)).withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(inSeason ? Icons.wb_sunny_outlined : Icons.ac_unit, size: 13, color: Colors.white),
          const SizedBox(width: 4),
          Text(inSeason ? 'in_season'.tr : label,
              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
        ]),
      );
}

/// Small square photo card with only the place name (home tab strip).
class DestinationPhotoCard extends StatelessWidget {
  const DestinationPhotoCard(this.d, {super.key, this.width = 112, this.height = 132});
  final Destination d;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: width,
        height: height,
        child: Material(
          borderRadius: BorderRadius.circular(AppRadius.md),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => Get.toNamed(Routes.destination, arguments: d),
            child: Stack(fit: StackFit.expand, children: [
              Hero(tag: 'dest_${d.slug}', child: AppNetworkImage(d.cover, radius: 0)),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xB3000000)],
                    stops: [0.45, 1],
                  ),
                ),
              ),
              Positioned(
                left: 10,
                right: 8,
                bottom: 10,
                child: Text(d.shortTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
              ),
            ]),
          ),
        ),
      );
}

/// Horizontal strip of destination photo cards for the home tab.
class DestinationStrip extends StatelessWidget {
  const DestinationStrip({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<DestinationsController>();
    return Obx(() {
      if (c.items.isEmpty) {
        if (!c.loading.value) return const SizedBox.shrink();
        return SizedBox(
          height: 132,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: 4,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, __) => const Skeleton(width: 112, height: 132, radius: AppRadius.md),
          ),
        );
      }
      return SizedBox(
        height: 132,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: c.items.length,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (_, i) => DestinationPhotoCard(c.items[i]),
        ),
      );
    });
  }
}
