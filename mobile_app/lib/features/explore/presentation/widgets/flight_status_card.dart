import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';

import '../controllers/explore_controllers.dart';
import 'risk_badge.dart';

/// Home card: "Skardu flights tomorrow morning: high chance of delay".
class FlightStatusCard extends StatelessWidget {
  const FlightStatusCard({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<FlightsController>();
    return Obx(() {
      final kdu = c.skardu;
      if (kdu == null) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Card(
          margin: EdgeInsets.zero,
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: RiskBadge.colorOf(kdu.riskNext).withValues(alpha: 0.12),
              child: Icon(Icons.flight, color: RiskBadge.colorOf(kdu.riskNext)),
            ),
            title: Text('skardu_flights'.tr, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text('${'next_morning'.tr} · ${kdu.description}'),
            trailing: RiskBadge(kdu.riskNext),
            onTap: () => Get.toNamed(Routes.flights),
          ),
        ),
      );
    });
  }
}
