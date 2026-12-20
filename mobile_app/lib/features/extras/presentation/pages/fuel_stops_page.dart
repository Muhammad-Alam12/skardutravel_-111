import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../controllers/planning_controllers.dart';

class FuelStopsPage extends GetView<FuelStopsController> {
  const FuelStopsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('fuel_stops'.tr)),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        TextField(
          textInputAction: TextInputAction.search,
          decoration: const InputDecoration(prefixIcon: Icon(Icons.flag_outlined), hintText: 'Where are you driving to? (e.g. Deosai, Khaplu)'),
          onSubmitted: controller.find,
        ),
        Obx(() => Column(children: [
              if (controller.loading.value) const LinearProgressIndicator(),
              if (controller.error.value != null)
                Padding(padding: const EdgeInsets.all(8), child: Text(controller.error.value!)),
              ...controller.suggestions.map((p) => ListTile(
                    leading: const Icon(Icons.place_outlined),
                    title: Text(p.name),
                    onTap: () => controller.choose(p),
                  )),
              if (controller.destination.value != null && controller.info.value != null) ..._result(context),
            ])),
      ]),
    );
  }

  List<Widget> _result(BuildContext context) {
    final info = controller.info.value!;
    final warn = info.longestGapKm > 120;
    return [
      const SizedBox(height: 12),
      Card(
        color: warn ? Colors.orange.shade50 : null,
        child: ListTile(
          leading: Icon(warn ? Icons.warning_amber_rounded : Icons.local_gas_station, color: warn ? Colors.orange : null),
          title: Text('To ${controller.destination.value!.name}'),
          subtitle: Text('${info.stations.length} fuel stop(s) · longest gap ${Fmt.km(info.longestGapKm)}'
              '${warn ? '\nFill up fully and carry spare fuel.' : ''}'),
        ),
      ),
      if (info.stations.isEmpty) const EmptyView(message: 'No fuel stations known along this route', icon: Icons.local_gas_station_outlined),
      ...info.stations.map((s) => ListTile(
            leading: const Icon(Icons.local_gas_station),
            title: Text(s.name),
            subtitle: Text('${Fmt.km(s.kmFromStart)} from start'),
          )),
    ];
  }
}
