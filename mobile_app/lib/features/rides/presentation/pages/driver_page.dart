import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../../domain/entities/ride.dart';
import '../controllers/driver_controller.dart';

class DriverPage extends GetView<DriverController> {
  const DriverPage({super.key});

  void _offerDialog(RideRequest req) {
    if (controller.vehicles.isEmpty) {
      Get.snackbar('Add a vehicle first', 'Go to the Vehicles tab to add your car or jeep.');
      return;
    }
    final fare = TextEditingController(text: req.proposedFare.toStringAsFixed(0));
    final msg = TextEditingController();
    final vehicleId = controller.vehicles.first.id.obs;
    Get.dialog(AlertDialog(
      title: Text('${req.pickupName} → ${req.dropName}'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('Rider offered ${Fmt.pkr(req.proposedFare)}'),
        Obx(() => DropdownButton<int>(
              isExpanded: true,
              value: vehicleId.value,
              items: controller.vehicles.map((v) => DropdownMenuItem(value: v.id, child: Text(v.label))).toList(),
              onChanged: (v) => vehicleId.value = v ?? vehicleId.value,
            )),
        TextField(controller: fare, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Your fare (Rs)')),
        TextField(controller: msg, decoration: const InputDecoration(labelText: 'Message (optional)')),
      ]),
      actions: [
        TextButton(onPressed: Get.back, child: const Text('Cancel')),
        FilledButton(
          onPressed: () async {
            final ok = await controller.makeOffer(req, vehicleId.value, double.tryParse(fare.text) ?? req.proposedFare, msg.text);
            if (ok) Get.back();
          },
          child: const Text('Send offer'),
        ),
      ],
    ));
  }

  void _vehicleDialog() {
    final model = TextEditingController();
    final plate = TextEditingController();
    final seats = TextEditingController(text: '4');
    final type = 'car'.obs;
    Get.dialog(AlertDialog(
      title: const Text('Add vehicle'),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Obx(() => Wrap(spacing: 6, children: [
                for (final t in ['car', 'jeep', '4x4', 'coaster', 'bike'])
                  ChoiceChip(label: Text(t), selected: type.value == t, onSelected: (_) => type.value = t),
              ])),
          TextField(controller: model, decoration: const InputDecoration(labelText: 'Make & model (e.g. Toyota Prado)')),
          TextField(controller: plate, decoration: const InputDecoration(labelText: 'Plate number')),
          TextField(controller: seats, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Seats')),
        ]),
      ),
      actions: [
        TextButton(onPressed: Get.back, child: const Text('Cancel')),
        FilledButton(
          onPressed: () async {
            if (model.text.trim().isEmpty) return;
            final ok = await controller.addVehicle({
              'type': type.value,
              'make_model': model.text.trim(),
              'plate_number': plate.text.trim(),
              'seats': int.tryParse(seats.text) ?? 4,
              'photos': <String>[],
              'documents': <String>[],
            });
            if (ok) Get.back();
          },
          child: const Text('Save'),
        ),
      ],
    ));
  }

  void _routeDialog() {
    if (controller.vehicles.isEmpty) {
      Get.snackbar('Add a vehicle first', 'Routes need a vehicle.');
      return;
    }
    final from = TextEditingController();
    final to = TextEditingController();
    final fare = TextEditingController();
    final notes = TextEditingController();
    final vehicleId = controller.vehicles.first.id.obs;
    Get.dialog(AlertDialog(
      title: const Text('Add fixed route'),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Obx(() => DropdownButton<int>(
                isExpanded: true,
                value: vehicleId.value,
                items: controller.vehicles.map((v) => DropdownMenuItem(value: v.id, child: Text(v.label))).toList(),
                onChanged: (v) => vehicleId.value = v ?? vehicleId.value,
              )),
          TextField(controller: from, decoration: const InputDecoration(labelText: 'From (e.g. Skardu)')),
          TextField(controller: to, decoration: const InputDecoration(labelText: 'To (e.g. Deosai)')),
          TextField(controller: fare, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Fare (Rs)')),
          TextField(controller: notes, decoration: const InputDecoration(labelText: 'Notes')),
        ]),
      ),
      actions: [
        TextButton(onPressed: Get.back, child: const Text('Cancel')),
        FilledButton(
          onPressed: () async {
            final f = double.tryParse(fare.text);
            if (from.text.trim().isEmpty || to.text.trim().isEmpty || f == null) return;
            final ok = await controller.addRoute({
              'vehicle_id': vehicleId.value,
              'from_name': from.text.trim(),
              'to_name': to.text.trim(),
              'fare': f,
              'notes': notes.text.trim(),
            });
            if (ok) Get.back();
          },
          child: const Text('Save'),
        ),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Driver mode'),
          actions: [
            Obx(() => Row(children: [
                  Text(controller.online.value ? 'Online' : 'Offline'),
                  Switch(value: controller.online.value, onChanged: controller.toggleOnline),
                ])),
          ],
          bottom: const TabBar(tabs: [Tab(text: 'Requests'), Tab(text: 'Vehicles'), Tab(text: 'Routes')]),
        ),
        body: Obx(() {
          if (controller.loading.value && controller.vehicles.isEmpty && controller.requests.isEmpty) return const LoadingView();
          return TabBarView(children: [
            RefreshIndicator(
              onRefresh: controller.loadRequests,
              child: controller.requests.isEmpty
                  ? ListView(children: const [EmptyView(message: 'No open ride requests nearby. Pull to refresh.')])
                  : ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: controller.requests.length,
                      itemBuilder: (_, i) {
                        final r = controller.requests[i];
                        return Card(
                          child: ListTile(
                            title: Text('${r.pickupName} → ${r.dropName}'),
                            subtitle: Text([
                              Fmt.pkr(r.proposedFare),
                              r.vehicleType,
                              '${r.passengers} pax',
                              if (r.distanceKm != null) '${Fmt.km(r.distanceKm)} away',
                              if (r.departAt != null) Fmt.dateTime(r.departAt),
                            ].join(' · ')),
                            trailing: FilledButton.tonal(onPressed: () => _offerDialog(r), child: const Text('Offer')),
                          ),
                        );
                      },
                    ),
            ),
            Scaffold(
              floatingActionButton: FloatingActionButton(onPressed: _vehicleDialog, child: const Icon(Icons.add)),
              body: controller.vehicles.isEmpty
                  ? const EmptyView(message: 'No vehicles yet')
                  : ListView(
                      padding: const EdgeInsets.all(12),
                      children: controller.vehicles
                          .map((v) => Card(
                                child: ListTile(
                                  leading: const Icon(Icons.directions_car),
                                  title: Text(v.makeModel),
                                  subtitle: Text('${v.type} · ${v.seats} seats · ${v.plateNumber ?? ''}'),
                                  trailing: v.status == null ? null : StatusChip(v.status!),
                                ),
                              ))
                          .toList(),
                    ),
            ),
            Scaffold(
              floatingActionButton: FloatingActionButton(onPressed: _routeDialog, child: const Icon(Icons.add_road)),
              body: controller.routes.isEmpty
                  ? const EmptyView(message: 'No fixed routes yet')
                  : ListView(
                      padding: const EdgeInsets.all(12),
                      children: controller.routes
                          .map((r) => Card(
                                child: ListTile(
                                  title: Text('${r.fromName} → ${r.toName}'),
                                  subtitle: Text(Fmt.pkr(r.fare)),
                                  trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => controller.deleteRoute(r)),
                                ),
                              ))
                          .toList(),
                    ),
            ),
          ]);
        }),
      ),
    );
  }
}
