import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../../domain/entities/planned_trip.dart';
import '../controllers/planner_controller.dart';

class PlannerDetailPage extends GetView<PlannerDetailController> {
  const PlannerDetailPage({super.key});

  void _addItem(PlannedTrip t) {
    final title = TextEditingController();
    final time = TextEditingController();
    final notes = TextEditingController();
    final maxDay = t.startDate != null && t.endDate != null ? t.endDate!.difference(t.startDate!).inDays + 1 : 14;
    final day = 1.obs;
    Get.dialog(AlertDialog(
      title: const Text('Add to plan'),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Obx(() => Row(children: [
                const Text('Day'),
                const Spacer(),
                IconButton(onPressed: () => day.value = (day.value - 1).clamp(1, maxDay), icon: const Icon(Icons.remove)),
                Text('${day.value}'),
                IconButton(onPressed: () => day.value = (day.value + 1).clamp(1, maxDay), icon: const Icon(Icons.add)),
              ])),
          TextField(controller: title, decoration: const InputDecoration(labelText: 'What (e.g. Shangrila lake)')),
          const SizedBox(height: 8),
          TextField(controller: time, decoration: const InputDecoration(labelText: 'Time (e.g. 09:00)')),
          const SizedBox(height: 8),
          TextField(controller: notes, decoration: const InputDecoration(labelText: 'Notes')),
        ]),
      ),
      actions: [
        TextButton(onPressed: Get.back, child: Text('cancel'.tr)),
        FilledButton(
          onPressed: () async {
            if (await controller.addItem(day.value, title.text, time: time.text.trim(), notes: notes.text.trim())) Get.back();
          },
          child: Text('save'.tr),
        ),
      ],
    ));
  }

  void _addMember() {
    final who = TextEditingController();
    Get.dialog(AlertDialog(
      title: const Text('Invite a friend'),
      content: TextField(controller: who, decoration: const InputDecoration(labelText: 'Their email or phone (must have an account)')),
      actions: [
        TextButton(onPressed: Get.back, child: Text('cancel'.tr)),
        FilledButton(
          onPressed: () async {
            if (await controller.addMember(who.text)) Get.back();
          },
          child: const Text('Add'),
        ),
      ],
    ));
  }

  void _addExpense(PlannedTrip t) {
    final title = TextEditingController();
    final amount = TextEditingController();
    final payer = RxnInt();
    Get.dialog(AlertDialog(
      title: const Text('Add expense'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: title, decoration: const InputDecoration(labelText: 'For (e.g. Jeep to Deosai)')),
        const SizedBox(height: 8),
        TextField(controller: amount, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Amount (Rs)')),
        const SizedBox(height: 8),
        Obx(() => DropdownButtonFormField<int?>(
              initialValue: payer.value,
              decoration: const InputDecoration(labelText: 'Paid by'),
              items: [
                const DropdownMenuItem<int?>(value: null, child: Text('Me')),
                ...t.members.map((m) => DropdownMenuItem<int?>(value: m.userId, child: Text(m.name))),
              ],
              onChanged: (v) => payer.value = v,
            )),
      ]),
      actions: [
        TextButton(onPressed: Get.back, child: Text('cancel'.tr)),
        FilledButton(
          onPressed: () async {
            if (await controller.addExpense(title.text, double.tryParse(amount.text.trim()), payer.value)) Get.back();
          },
          child: Text('save'.tr),
        ),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final t = controller.trip.value;
      if (t == null) {
        return Scaffold(
          appBar: AppBar(),
          body: controller.error.value != null ? ErrorView(message: controller.error.value!, onRetry: controller.load) : const LoadingView(),
        );
      }
      return DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(
            title: Text(t.title),
            bottom: const TabBar(tabs: [Tab(text: 'Plan'), Tab(text: 'People'), Tab(text: 'Costs')]),
          ),
          body: Column(children: [
            if (controller.busy.value) const LinearProgressIndicator(),
            Expanded(
              child: TabBarView(children: [
                _plan(context, t),
                _people(t),
                _costs(context, t),
              ]),
            ),
          ]),
        ),
      );
    });
  }

  Widget _plan(BuildContext context, PlannedTrip t) {
    final days = t.byDay;
    return ListView(padding: const EdgeInsets.all(12), children: [
      if (t.startDate != null)
        Text('${Fmt.date(t.startDate)} → ${Fmt.date(t.endDate)} · ${t.people} people', style: Theme.of(context).textTheme.bodySmall),
      if (t.notes != null && t.notes!.isNotEmpty) Text(t.notes!),
      if (days.isEmpty) const EmptyView(message: 'Nothing planned yet. Add places, hotels and activities day by day.', icon: Icons.event_note_outlined),
      for (final e in days.entries) ...[
        SectionHeader(t.startDate == null ? 'Day ${e.key}' : 'Day ${e.key} · ${Fmt.date(t.startDate!.add(Duration(days: e.key - 1)))}'),
        ...e.value.map((i) => Card(
              child: ListTile(
                leading: Text(i.time ?? '--:--'),
                title: Text(i.title),
                subtitle: i.notes == null || i.notes!.isEmpty ? null : Text(i.notes!),
                trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => controller.deleteItem(i)),
              ),
            )),
      ],
      const SizedBox(height: 8),
      OutlinedButton.icon(onPressed: () => _addItem(t), icon: const Icon(Icons.add), label: const Text('Add plan item')),
    ]);
  }

  Widget _people(PlannedTrip t) => ListView(padding: const EdgeInsets.all(12), children: [
        ...t.members.map((m) => Card(
              child: ListTile(
                leading: CircleAvatar(child: Text(m.name.isEmpty ? '?' : m.name[0].toUpperCase())),
                title: Text(m.name),
                subtitle: Text(m.userId == t.ownerId ? 'Organiser' : 'Member'),
              ),
            )),
        const SizedBox(height: 8),
        OutlinedButton.icon(onPressed: _addMember, icon: const Icon(Icons.person_add_alt), label: const Text('Invite a friend')),
      ]);

  Widget _costs(BuildContext context, PlannedTrip t) => RefreshIndicator(
        onRefresh: () => ApiCache.forceNetwork(controller.loadSplit),
        child: ListView(padding: const EdgeInsets.all(12), children: [
          Obx(() {
            final s = controller.split.value;
            if (s == null) return const SizedBox.shrink();
            return Card(
              color: Theme.of(context).colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Total ${Fmt.pkr(s.total)} · ${Fmt.pkr(s.perPerson)} each', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 6),
                  ...s.balances.map((b) => Text(
                        b.balance >= 0
                            ? '${b.name} gets back ${Fmt.pkr(b.balance)}'
                            : '${b.name} owes ${Fmt.pkr(-b.balance)}',
                        style: TextStyle(color: b.balance >= 0 ? Colors.green.shade800 : Colors.red.shade700),
                      )),
                ]),
              ),
            );
          }),
          ...t.expenses.map((e) => ListTile(
                leading: const Icon(Icons.receipt_long_outlined),
                title: Text(e.title),
                subtitle: Text('Paid by ${t.memberName(e.paidByUserId)}'),
                trailing: Text(Fmt.pkr(e.amount)),
              )),
          const SizedBox(height: 8),
          OutlinedButton.icon(onPressed: () => _addExpense(t), icon: const Icon(Icons.add), label: const Text('Add expense')),
        ]),
      );
}
