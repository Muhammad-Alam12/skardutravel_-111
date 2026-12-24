import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/app/theme/app_theme.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';
import 'package:skardu_travel/core/widgets/ui_kit.dart';
import 'package:skardu_travel/features/map/presentation/pages/map_page.dart' show categoryIcon;

import '../../domain/entities/explore_entities.dart';
import '../controllers/explore_controllers.dart';

const _monthNames = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October',
  'November', 'December'];

/// Colours of the budget parts (stay, transport, fuel, food, other).
const budgetColors = <String, Color>{
  'hotel': AppColors.primary,
  'transport': AppColors.accent,
  'fuel': Color(0xFF8BB8D8),
  'food': Color(0xFFF6C77A),
  'other': Color(0xFFB0BEC5),
};

/// The smart planner's result: chips, a day-by-day timeline, and a budget card with a "Save trip" button.
class PlanResultPage extends GetView<SmartPlannerController> {
  const PlanResultPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final p = controller.plan.value;
      if (p == null) return Scaffold(appBar: AppBar(), body: const EmptyView());
      final t = Theme.of(context).textTheme;
      final start = controller.startDate.value;
      return Scaffold(
        appBar: AppBar(),
        body: ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 24), children: [
          Text(p.title, style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w500)),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            _Chip(Icons.calendar_month_outlined,
                start == null ? _monthNames[controller.month.value - 1] : DateFormat('d MMM').format(start)),
            _Chip(Icons.person_outline, '${controller.people.value} ${'people'.tr.toLowerCase()}'),
            _Chip(Icons.speed, 'pace_${controller.pace.value}'.tr),
            _Chip(Icons.route, '${p.distanceKm} km'),
          ]),
          if (p.warnings.isNotEmpty) ...[
            const SizedBox(height: 14),
            SoftCard(
              color: AppColors.warning.withValues(alpha: 0.12),
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Icon(Icons.warning_amber_rounded, color: AppColors.warning),
                  const SizedBox(width: 8),
                  Text('before_you_go'.tr, style: const TextStyle(fontWeight: FontWeight.w700)),
                ]),
                const SizedBox(height: 6),
                for (final w in p.warnings) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('• $w', style: t.bodySmall)),
              ]),
            ),
          ],
          const SizedBox(height: 8),
          for (final d in p.days) _DayTimeline(day: d, start: start),
        ]),
        bottomNavigationBar: _BudgetBar(plan: p),
      );
    });
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.icon, this.label);
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(10)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 16, color: Colors.white),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
        ]),
      );
}

class _DayTimeline extends StatelessWidget {
  const _DayTimeline({required this.day, required this.start});
  final PlanDay day;
  final DateTime? start;

  static IconData iconFor(PlanItem i) => switch (i.kind) {
        'travel' => Icons.directions_bus_outlined,
        'buffer' => Icons.self_improvement,
        'free' => Icons.storefront_outlined,
        _ => i.category == null ? Icons.place_outlined : categoryIcon(i.category!),
      };

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final date = start?.add(Duration(days: day.day - 1));
    final entries = [
      for (final i in day.items) (i.time, iconFor(i), i.title, i.notes ?? (i.category?.replaceAll('_', ' ') ?? '')),
      if (day.stayName != null) ('', Icons.bed_outlined, day.stayName!, 'overnight_stay'.tr),
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text.rich(TextSpan(children: [
          TextSpan(text: '${'day'.tr} ${day.day}', style: const TextStyle(fontWeight: FontWeight.w700)),
          TextSpan(
            text: date == null ? ' · ${day.regionTitle}' : ', ${DateFormat('d MMM').format(date)} · ${day.regionTitle}',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
        ]), style: t.titleMedium),
        const SizedBox(height: 10),
        for (var k = 0; k < entries.length; k++)
          IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SizedBox(
                width: 46,
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(entries[k].$1, style: t.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                ),
              ),
              SizedBox(
                width: 34,
                child: Column(children: [
                  Icon(entries[k].$2, size: 20, color: k == 0 ? AppColors.accent : scheme.primary),
                  if (k < entries.length - 1)
                    Expanded(child: Container(width: 1.5, color: scheme.outlineVariant, margin: const EdgeInsets.symmetric(vertical: 4))),
                ]),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(entries[k].$3, style: t.titleSmall),
                    if (entries[k].$4.isNotEmpty)
                      Text(entries[k].$4, style: t.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                  ]),
                ),
              ),
            ]),
          ),
      ]),
    );
  }
}

/// Sticky card: estimated total, a stacked bar of where the money goes, and "Save trip".
class _BudgetBar extends GetView<SmartPlannerController> {
  const _BudgetBar({required this.plan});
  final ItineraryPlan plan;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final parts = plan.budgetParts.entries.where((e) => e.value > 0).toList();
    final sum = parts.fold<double>(0, (a, e) => a + e.value);
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
        decoration: AppDecor.card(context, radius: AppRadius.xl),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('estimated'.tr, style: t.bodySmall),
              Text(Fmt.pkr(plan.budgetTotal), style: t.titleLarge?.copyWith(fontWeight: FontWeight.w500)),
              Text('${Fmt.pkr(plan.budgetPerPerson)} ${'per_person'.tr}', style: t.bodySmall),
              if (sum > 0) ...[
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: SizedBox(
                    height: 18,
                    child: Row(children: [
                      for (final e in parts)
                        Expanded(
                          flex: (e.value / sum * 1000).round().clamp(1, 1000),
                          child: Container(
                            color: budgetColors[e.key] ?? Colors.grey,
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.only(left: 4),
                            child: e.value / sum >= 0.12
                                ? Text('${(e.value / sum * 100).round()}%',
                                    maxLines: 1,
                                    overflow: TextOverflow.clip,
                                    style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.w700))
                                : null,
                          ),
                        ),
                    ]),
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(spacing: 10, runSpacing: 2, children: [
                  for (final e in parts)
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      StatusDot(budgetColors[e.key] ?? Colors.grey, size: 8),
                      const SizedBox(width: 4),
                      Text('budget_${e.key}'.tr, style: t.bodySmall),
                    ]),
                ]),
              ],
            ]),
          ),
          const SizedBox(width: 10),
          Obx(() => FilledButton.icon(
                key: const Key('save_trip'),
                style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md))),
                onPressed: controller.saving.value
                    ? null
                    : () async {
                        final id = await controller.save();
                        if (id != null && id > 0) Get.toNamed(Routes.plannerDetail, arguments: id);
                      },
                icon: const Icon(Icons.bookmark_add_outlined),
                label: Text('save_trip'.tr),
              )),
        ]),
      ),
    );
  }
}
