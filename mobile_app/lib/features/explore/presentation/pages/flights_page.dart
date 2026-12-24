import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/app/theme/app_theme.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:skardu_travel/core/widgets/skeleton.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../../domain/entities/explore_entities.dart';
import '../controllers/explore_controllers.dart';
import '../widgets/risk_badge.dart';

/// Chance of weather delays for the morning flights at Skardu, Gilgit and Islamabad:
/// one card per airport over a blue header.
class FlightsPage extends GetView<FlightsController> {
  const FlightsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => ApiCache.forceNetwork(controller.load),
        child: Stack(children: [
          Container(height: top + 200, color: AppColors.primary),
          ListView(padding: EdgeInsets.fromLTRB(16, top + 4, 16, 24), children: [
            Row(children: [
              IconButton(
                tooltip: 'back'.tr,
                onPressed: Get.back,
                icon: const Icon(Icons.arrow_back, color: Colors.white),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'retry'.tr,
                onPressed: controller.load,
                icon: const Icon(Icons.refresh, color: Colors.white),
              ),
            ]),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 18),
              child: Text('flight_conditions'.tr,
                  style: t.headlineMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w500)),
            ),
            Obx(() {
              final d = controller.data.value;
              if (d == null) {
                if (controller.loading.value) {
                  return const Column(children: [
                    Skeleton(height: 170, radius: AppRadius.lg),
                    SizedBox(height: 14),
                    Skeleton(height: 170, radius: AppRadius.lg),
                    SizedBox(height: 14),
                    Skeleton(height: 170, radius: AppRadius.lg),
                  ]);
                }
                return Card(
                  child: EmptyView(
                    message: 'weather_unavailable'.tr,
                    icon: Icons.cloud_off_outlined,
                    actionLabel: 'retry'.tr,
                    onAction: controller.load,
                  ),
                );
              }
              final airports = d.airports.where((a) => !a.unavailable).toList();
              return Column(children: [
                for (final a in airports) _AirportCard(a),
                const SizedBox(height: 12),
                Text('flights_footer'.tr,
                    textAlign: TextAlign.center,
                    style: t.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                if (d.note.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(d.note,
                      textAlign: TextAlign.center,
                      style: t.bodySmall?.copyWith(color: Theme.of(context).colorScheme.outline)),
                ],
              ]);
            }),
          ]),
        ]),
      ),
    );
  }
}

class _AirportCard extends StatelessWidget {
  const _AirportCard(this.a);
  final AirportOutlook a;

  static IconData skyIcon(AirportOutlook a) {
    final c = a.cloudCover ?? 0;
    if (c < 20) return Icons.wb_sunny_outlined;
    return Icons.cloud_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final c = a.cloudCover;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: AppDecor.card(context),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 14, 14),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(a.code, style: t.headlineMedium?.copyWith(fontWeight: FontWeight.w700, letterSpacing: 0.5)),
                Text(a.name, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w400)),
              ]),
            ),
            if (a.temperatureC != null) ...[
              Text('${a.temperatureC!.round()}°C', style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w400)),
              const SizedBox(width: 10),
            ],
            Flexible(child: RiskBadge(a.riskNext, solid: true)),
          ]),
        ),
        Divider(height: 1, color: scheme.outlineVariant),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(children: [
            _Stat(skyIcon(a), c == null ? '--' : (c < 20 ? 'clear'.tr : '${c.round()}%')),
            _Stat(Icons.visibility_outlined, a.visibilityKm == null ? '--' : (a.visibilityKm! >= 10 ? '>10 km' : '${a.visibilityKm} km')),
            _Stat(Icons.air, a.gustsKmh == null ? '--' : (a.gustsKmh! < 5 ? '<5 km/h' : '${a.gustsKmh!.round()} km/h')),
          ]),
        ),
        if (a.reasonsNext.isNotEmpty || a.description.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
            child: Text(
              [
                '${'next_morning'.tr}${a.nextDate.isEmpty ? '' : ' (${a.nextDate})'}',
                if (a.reasonsNext.isNotEmpty) a.reasonsNext.join(', ') else a.description,
              ].join(': '),
              style: t.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
      ]),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(children: [
          Icon(icon, size: 26),
          const SizedBox(height: 6),
          Text(text, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w400)),
        ]),
      );
}
