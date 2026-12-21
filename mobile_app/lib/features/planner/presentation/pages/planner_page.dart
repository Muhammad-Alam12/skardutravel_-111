import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../../domain/usecases/planner_usecases.dart';
import '../controllers/planner_controller.dart';

class PlannerPage extends GetView<PlannerController> {
  const PlannerPage({super.key});

  Future<void> _new(BuildContext context) async {
    final title = TextEditingController();
    final people = 2.obs;
    final range = Rxn<DateTimeRange>();
    await Get.dialog(AlertDialog(
      title: const Text('New trip'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: title, decoration: const InputDecoration(labelText: 'Name (e.g. Skardu family trip)')),
        const SizedBox(height: 8),
        Obx(() => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.date_range),
              title: Text(range.value == null ? 'Pick dates (optional)' : '${Fmt.date(range.value!.start)} → ${Fmt.date(range.value!.end)}'),
              onTap: () async {
                final now = DateTime.now();
                range.value = await showDateRangePicker(
                      context: context,
                      firstDate: DateTime(now.year, now.month, now.day),
                      lastDate: now.add(const Duration(days: 730)),
                    ) ??
                    range.value;
              },
            )),
        Obx(() => Row(children: [
              const Text('People'),
              const Spacer(),
              IconButton(onPressed: () => people.value = (people.value - 1).clamp(1, 50), icon: const Icon(Icons.remove)),
              Text('${people.value}'),
              IconButton(onPressed: () => people.value = (people.value + 1).clamp(1, 50), icon: const Icon(Icons.add)),
            ])),
      ]),
      actions: [
        TextButton(onPressed: Get.back, child: Text('cancel'.tr)),
        FilledButton(
          onPressed: () async {
            final t = await controller.create(NewTripParams(
              title: title.text,
              start: range.value?.start,
              end: range.value?.end,
              people: people.value,
            ));
            if (t != null) {
              Get.back();
              Get.toNamed(Routes.plannerDetail, arguments: t);
            }
          },
          child: Text('save'.tr),
        ),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('trip_planner'.tr)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _new(context),
        icon: const Icon(Icons.add),
        label: const Text('New trip'),
      ),
      body: Obx(() {
        if (controller.loading.value && controller.trips.isEmpty) return const LoadingView();
        if (controller.error.value != null && controller.trips.isEmpty) {
          return ErrorView(message: controller.error.value!, onRetry: controller.load);
        }
        if (controller.trips.isEmpty) {
          return const EmptyView(message: 'Plan your days, invite friends and split costs.', icon: Icons.edit_calendar_outlined);
        }
        return RefreshIndicator(
          onRefresh: () => ApiCache.forceNetwork(controller.load),
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
            itemCount: controller.trips.length,
            itemBuilder: (_, i) {
              final t = controller.trips[i];
              return Card(
                child: ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.map_outlined)),
                  title: Text(t.title),
                  subtitle: Text([
                    if (t.startDate != null) '${Fmt.date(t.startDate)} → ${Fmt.date(t.endDate)}',
                    '${t.items.length} plan item(s)',
                    '${t.members.length} member(s)',
                    if (t.totalSpent > 0) 'spent ${Fmt.pkr(t.totalSpent)}',
                  ].join(' · ')),
                  onTap: () async {
                    await Get.toNamed(Routes.plannerDetail, arguments: t);
                    controller.load();
                  },
                  trailing: PopupMenuButton<String>(
                    onSelected: (_) => controller.delete(t),
                    itemBuilder: (_) => const [PopupMenuItem(value: 'delete', child: Text('Delete'))],
                  ),
                ),
              );
            },
          ),
        );
      }),
    );
  }
}
