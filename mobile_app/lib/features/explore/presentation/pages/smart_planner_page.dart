import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/utils/formatters.dart';

import '../controllers/explore_controllers.dart';
import 'plan_result_page.dart';

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// Builds a day-by-day itinerary from the traveller's choices, then saves it to the trip planner.
class SmartPlannerPage extends GetView<SmartPlannerController> {
  const SmartPlannerPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text('smart_planner'.tr)),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 32), children: [
        Text('smart_planner_sub'.tr, style: t.bodyMedium),
        const SizedBox(height: 16),
        _Label('where'.tr),
        Obx(() => Wrap(spacing: 8, runSpacing: 4, children: [
              for (final e in SmartPlannerController.regionOptions.entries)
                FilterChip(
                  label: Text(e.value),
                  selected: controller.regions.contains(e.key),
                  onSelected: (_) => controller.toggleRegion(e.key),
                ),
            ])),
        const SizedBox(height: 12),
        _Label('interests'.tr),
        Obx(() => Wrap(spacing: 8, runSpacing: 4, children: [
              for (final e in SmartPlannerController.interestOptions.entries)
                FilterChip(
                  label: Text(e.value),
                  selected: controller.interests.contains(e.key),
                  onSelected: (_) => controller.toggleInterest(e.key),
                ),
            ])),
        const SizedBox(height: 12),
        Obx(() => _Stepper(
              label: 'days'.tr,
              value: controller.days.value,
              min: 1,
              max: 21,
              onChanged: (v) => controller.days.value = v,
            )),
        Obx(() => _Stepper(
              label: 'people'.tr,
              value: controller.people.value,
              min: 1,
              max: 30,
              onChanged: (v) => controller.people.value = v,
            )),
        const SizedBox(height: 8),
        Obx(() {
          final d = controller.startDate.value;
          return ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event),
            title: Text(d == null ? '${'travel_month'.tr}: ${_months[controller.month.value - 1]}' : Fmt.date(d)),
            subtitle: Text('pick_start_date'.tr),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              final now = DateTime.now();
              final picked = await showDatePicker(
                context: context,
                firstDate: now,
                lastDate: now.add(const Duration(days: 540)),
                initialDate: d ?? now.add(const Duration(days: 14)),
              );
              if (picked != null) controller.setStart(picked);
            },
          );
        }),
        const SizedBox(height: 4),
        _Label('pace'.tr),
        Obx(() => SegmentedButton<String>(
              segments: [
                for (final p in SmartPlannerController.paces) ButtonSegment(value: p, label: Text('pace_$p'.tr)),
              ],
              selected: {controller.pace.value},
              onSelectionChanged: (s) => controller.pace.value = s.first,
            )),
        const SizedBox(height: 12),
        _Label('stay_level'.tr),
        Obx(() => SegmentedButton<String>(
              segments: [
                for (final h in SmartPlannerController.hotelLevels) ButtonSegment(value: h, label: Text(h.capitalizeFirst!)),
              ],
              selected: {controller.hotelLevel.value},
              onSelectionChanged: (s) => controller.hotelLevel.value = s.first,
            )),
        const SizedBox(height: 20),
        Obx(() => FilledButton.icon(
              onPressed: controller.loading.value
                  ? null
                  : () async {
                      await controller.generate();
                      if (controller.plan.value != null && controller.error.value == null) {
                        Get.to(() => const PlanResultPage());
                      }
                    },
              icon: controller.loading.value
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.auto_awesome),
              label: Text('build_my_plan'.tr),
            )),
        Obx(() {
          final e = controller.error.value;
          if (e == null) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(e, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          );
        }),
        Obx(() {
          final p = controller.plan.value;
          if (p == null) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Card(
              child: ListTile(
                leading: const Icon(Icons.map_outlined),
                title: Text(p.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: Text('${p.daysCount} ${'days'.tr} · ${Fmt.pkr(p.budgetTotal)}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Get.to(() => const PlanResultPage()),
              ),
            ),
          );
        }),
      ]),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text, style: Theme.of(context).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
      );
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.label, required this.value, required this.min, required this.max, required this.onChanged});
  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Row(children: [
        Text(label, style: Theme.of(context).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
        const Spacer(),
        IconButton.filledTonal(onPressed: value > min ? () => onChanged(value - 1) : null, icon: const Icon(Icons.remove)),
        SizedBox(width: 40, child: Text('$value', textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium)),
        IconButton.filledTonal(onPressed: value < max ? () => onChanged(value + 1) : null, icon: const Icon(Icons.add)),
      ]);
}
