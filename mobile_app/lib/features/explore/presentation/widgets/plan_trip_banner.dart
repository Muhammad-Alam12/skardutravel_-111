import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';

/// "Plan my trip in 10 seconds" call to action on the home tab.
class PlanTripBanner extends StatelessWidget {
  const PlanTripBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Material(
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Get.toNamed(Routes.smartPlanner),
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [scheme.tertiary, scheme.primary]),
            ),
            padding: const EdgeInsets.all(18),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('smart_planner'.tr,
                      style: t.titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text('smart_planner_sub'.tr,
                      style: t.bodySmall?.copyWith(color: Colors.white.withValues(alpha: 0.9))),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30)),
                    child: Text('plan_my_trip'.tr,
                        style: TextStyle(color: scheme.primary, fontWeight: FontWeight.w700)),
                  ),
                ]),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.auto_awesome, color: Colors.white, size: 56),
            ]),
          ),
        ),
      ),
    );
  }
}
