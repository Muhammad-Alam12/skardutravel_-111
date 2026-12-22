import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/utils/formatters.dart';

import '../../domain/entities/explore_entities.dart';
import '../controllers/explore_controllers.dart';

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
              onPressed: controller.loading.value ? null : controller.generate,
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
          return p == null ? const SizedBox.shrink() : _PlanView(p);
        }),
      ]),
    );
  }
}

class _PlanView extends GetView<SmartPlannerController> {
  const _PlanView(this.p);
  final ItineraryPlan p;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 24),
      Text(p.title, style: t.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      Row(children: [
        _Stat(Icons.route, '${p.distanceKm} km', 'on_the_road'.tr),
        _Stat(Icons.payments_outlined, Fmt.pkr(p.budgetTotal), 'est_total'.tr),
        _Stat(Icons.person_outline, Fmt.pkr(p.budgetPerPerson), 'per_person'.tr),
      ]),
      if (p.warnings.isNotEmpty) ...[
        const SizedBox(height: 12),
        Card(
          color: scheme.errorContainer.withValues(alpha: 0.5),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(Icons.warning_amber_rounded, color: scheme.error),
                const SizedBox(width: 8),
                Text('before_you_go'.tr, style: const TextStyle(fontWeight: FontWeight.w700)),
              ]),
              const SizedBox(height: 6),
              ...p.warnings.map((w) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text('• $w', style: t.bodySmall),
                  )),
            ]),
          ),
        ),
      ],
      const SizedBox(height: 8),
      ...p.days.map((d) => _DayCard(d)),
      const SizedBox(height: 12),
      Obx(() => FilledButton.icon(
            onPressed: controller.saving.value
                ? null
                : () async {
                    final id = await controller.save();
                    if (id != null && id > 0) Get.toNamed(Routes.plannerDetail, arguments: id);
                  },
            icon: const Icon(Icons.bookmark_add_outlined),
            label: Text('save_to_trips'.tr),
          )),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: () => Get.toNamed(Routes.hotels),
        icon: const Icon(Icons.hotel_outlined),
        label: Text('book_stays'.tr),
      ),
    ]);
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard(this.d);
  final PlanDay d;

  static IconData _icon(String kind) => switch (kind) {
        'travel' => Icons.directions_car,
        'buffer' => Icons.beach_access_outlined,
        'free' => Icons.storefront_outlined,
        _ => Icons.place_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: scheme.primary,
              child: Text('${d.day}', style: TextStyle(color: scheme.onPrimary, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(d.regionTitle, style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700))),
          ]),
          const SizedBox(height: 6),
          ...d.items.map((i) => ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(_icon(i.kind), color: scheme.primary),
                title: Text('${i.time}  ${i.title}'),
                subtitle: i.notes == null || i.notes!.isEmpty ? null : Text(i.notes!),
              )),
          if (d.stayName != null)
            Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 4),
              child: Row(children: [
                Icon(Icons.nightlight_round, size: 16, color: scheme.tertiary),
                const SizedBox(width: 6),
                Expanded(child: Text(d.stayName!, style: t.bodySmall)),
              ]),
            ),
        ]),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.icon, this.value, this.label);
  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          child: Column(children: [
            Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 4),
            FittedBox(child: Text(value, style: t.titleSmall?.copyWith(fontWeight: FontWeight.w800))),
            Text(label, style: t.bodySmall, textAlign: TextAlign.center),
          ]),
        ),
      ),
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
