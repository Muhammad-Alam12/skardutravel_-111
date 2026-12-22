import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/widgets/app_network_image.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../../domain/entities/explore_entities.dart';
import '../widgets/destination_card.dart';

/// One destination: big photo, key facts, highlights, how to get there and a "Plan a trip here" button.
class DestinationDetailPage extends StatelessWidget {
  const DestinationDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    final a = Get.arguments;
    if (a is! Destination) return Scaffold(appBar: AppBar(), body: const EmptyView());
    final d = a;
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: CustomScrollView(slivers: [
        SliverAppBar(
          expandedHeight: 300,
          pinned: true,
          stretch: true,
          foregroundColor: Colors.white,
          backgroundColor: scheme.primary,
          flexibleSpace: FlexibleSpaceBar(
            title: Text(d.title, style: const TextStyle(fontWeight: FontWeight.w800)),
            background: Stack(fit: StackFit.expand, children: [
              Hero(tag: 'dest_${d.slug}', child: AppNetworkImage(d.cover, radius: 0)),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x66000000), Colors.transparent, Color(0xAA000000)],
                  ),
                ),
              ),
            ]),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
          sliver: SliverList.list(children: [
            Text(d.tagline, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              SeasonChip(inSeason: d.inSeason, label: d.seasonLabel),
              _Fact(Icons.calendar_month_outlined, '${'best_time'.tr}: ${d.seasonLabel}'),
              if (d.altitudeM > 0) _Fact(Icons.terrain, '${d.altitudeM} m'),
              _Fact(Icons.timelapse, '${d.idealDays} ${'days'.tr}'),
              if (d.hotelsCount > 0) _Fact(Icons.hotel_outlined, '${d.hotelsCount} ${'hotels'.tr}'),
              if (d.sightsCount > 0) _Fact(Icons.photo_camera_outlined, '${d.openNowCount}/${d.sightsCount} ${'open_now'.tr}'),
            ]),
            const SizedBox(height: 20),
            Text('highlights'.tr, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            ...d.highlights.map((h) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.star_rounded, color: scheme.tertiary),
                  title: Text(h),
                )),
            if (d.gettingThere.isNotEmpty) ...[
              const SizedBox(height: 12),
              Card(
                child: ListTile(
                  leading: Icon(Icons.route, color: scheme.primary),
                  title: Text('getting_there'.tr, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(d.gettingThere),
                ),
              ),
            ],
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Get.toNamed(Routes.hotels),
                  icon: const Icon(Icons.hotel_outlined),
                  label: Text('hotels'.tr),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Get.toNamed(Routes.weather),
                  icon: const Icon(Icons.cloud_outlined),
                  label: Text('weather'.tr),
                ),
              ),
            ]),
            if (d.photoCredit != null) ...[
              const SizedBox(height: 16),
              Text('Photo: ${d.photoCredit}', style: t.bodySmall?.copyWith(color: scheme.outline)),
            ],
          ]),
        ),
      ]),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Get.toNamed(Routes.smartPlanner, arguments: d.slug),
        icon: const Icon(Icons.auto_awesome),
        label: Text('plan_trip_here'.tr),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.icon, this.label);
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Chip(
        avatar: Icon(icon, size: 16),
        label: Text(label),
        visualDensity: VisualDensity.compact,
      );
}
