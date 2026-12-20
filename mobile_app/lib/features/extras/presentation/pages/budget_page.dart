import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/utils/formatters.dart';

import '../controllers/planning_controllers.dart';

class BudgetPage extends GetView<BudgetController> {
  const BudgetPage({super.key});

  Widget _stepper(String label, RxInt value, int min, int max) => Row(children: [
        Expanded(child: Text(label)),
        IconButton(onPressed: () => value.value = (value.value - 1).clamp(min, max), icon: const Icon(Icons.remove_circle_outline)),
        SizedBox(width: 32, child: Text('${value.value}', textAlign: TextAlign.center)),
        IconButton(onPressed: () => value.value = (value.value + 1).clamp(min, max), icon: const Icon(Icons.add_circle_outline)),
      ]);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text('budget'.tr)),
      body: Obx(() => ListView(padding: const EdgeInsets.all(16), children: [
            _stepper('Days', controller.days, 1, 60),
            _stepper('People', controller.people, 1, 50),
            const SizedBox(height: 8),
            const Text('Hotel level'),
            Wrap(spacing: 8, children: [
              for (final h in BudgetController.hotelLevels)
                ChoiceChip(label: Text(h), selected: controller.hotelLevel.value == h, onSelected: (_) => controller.hotelLevel.value = h),
            ]),
            const SizedBox(height: 8),
            const Text('Transport'),
            Wrap(spacing: 8, children: [
              for (final v in BudgetController.vehicles)
                ChoiceChip(label: Text(v), selected: controller.vehicle.value == v, onSelected: (_) => controller.vehicle.value = v),
            ]),
            const SizedBox(height: 8),
            Text('Driving distance: ${controller.distanceKm.value.round()} km'),
            Slider(
              value: controller.distanceKm.value,
              min: 0,
              max: 3000,
              divisions: 60,
              label: '${controller.distanceKm.value.round()} km',
              onChanged: (v) => controller.distanceKm.value = v,
            ),
            const Text('Islamabad → Skardu by road is about 650 km one way.', style: TextStyle(fontSize: 12)),
            const SizedBox(height: 12),
            FilledButton(onPressed: controller.loading.value ? null : controller.calculate, child: const Text('Calculate')),
            if (controller.error.value != null)
              Padding(padding: const EdgeInsets.only(top: 8), child: Text(controller.error.value!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
            if (controller.result.value != null) ...[
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(children: [
                    for (final e in {
                      'Hotels': controller.result.value!.hotel,
                      'Transport': controller.result.value!.transport,
                      'Fuel': controller.result.value!.fuel,
                      'Food': controller.result.value!.food,
                      'Other (tickets, tips)': controller.result.value!.other,
                    }.entries)
                      Row(children: [Expanded(child: Text(e.key)), Text(Fmt.pkr(e.value))]),
                    const Divider(),
                    Row(children: [
                      Expanded(child: Text('Total', style: t.titleMedium)),
                      Text(Fmt.pkr(controller.result.value!.total), style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                    ]),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: Text('≈ ${Fmt.pkr(controller.result.value!.total / controller.people.value)} per person', style: t.bodySmall),
                    ),
                  ]),
                ),
              ),
            ],
          ])),
    );
  }
}
