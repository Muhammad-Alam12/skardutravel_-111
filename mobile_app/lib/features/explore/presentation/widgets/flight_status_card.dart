import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/app/theme/app_theme.dart';
import 'package:skardu_travel/core/widgets/skeleton.dart';
import 'package:skardu_travel/core/widgets/ui_kit.dart';

import '../controllers/explore_controllers.dart';
import 'risk_badge.dart';

/// Home strip: "Skardu flights - Low delay risk" with a coloured Status pill (from /api/flights/conditions).
class FlightStatusCard extends StatelessWidget {
  const FlightStatusCard({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<FlightsController>();
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Obx(() {
      final kdu = c.skardu;
      if (kdu == null && c.loading.value) {
        return const Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Skeleton(height: 48, radius: AppRadius.md),
        );
      }
      final color = kdu == null ? scheme.outline : RiskBadge.colorOf(kdu.riskNext);
      final label = kdu == null
          ? 'flight_conditions'.tr
          : '${'skardu_flights'.tr} - ${'risk_${kdu.riskNext}'.tr}';
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: Material(
          color: dark ? scheme.surfaceContainerHigh : AppColors.tint,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.md),
            onTap: () {
              if (kdu == null) c.load();
              Get.toNamed(Routes.flights);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(children: [
                Icon(Icons.flight, color: scheme.onSurface, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
                StatusPill('status'.tr, color: color, solid: kdu != null, dense: true),
              ]),
            ),
          ),
        ),
      );
    });
  }
}
