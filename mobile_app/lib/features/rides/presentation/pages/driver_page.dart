import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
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

  /// Add (or edit) a vehicle on the full form, which includes the car-rental fields.
  Future<void> _vehicleForm([Vehicle? v]) async {
    final body = await Get.toNamed(Routes.vehicleForm, arguments: v);
    if (body is! Map<String, dynamic>) return;
    if (v == null) {
      await controller.addVehicle(body);
    } else {
      await controller.updateVehicle(v.id, body);
    }
  }

  void _confirmDeleteVehicle(Vehicle v) => Get.dialog(AlertDialog(
        title: Text('delete'.tr),
        content: Text('Remove ${v.makeModel}?'),
        actions: [
          TextButton(onPressed: Get.back, child: Text('cancel'.tr)),
          FilledButton(
            onPressed: () {
              Get.back();
              controller.deleteVehicle(v);
            },
            child: Text('delete'.tr),
          ),
        ],
      ));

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
              onRefresh: () => ApiCache.forceNetwork(controller.loadRequests),
              child: controller.requests.isEmpty
                  ? ListView(children: const [EmptyView(message: 'No open ride requests nearby. Pull to refresh.', icon: Icons.local_taxi_outlined)])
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
              floatingActionButton: FloatingActionButton(onPressed: _vehicleForm, child: const Icon(Icons.add)),
              body: controller.vehicles.isEmpty
                  ? const EmptyView(message: 'No vehicles yet', icon: Icons.directions_car_outlined)
                  : ListView(
                      padding: const EdgeInsets.all(12),
                      children: controller.vehicles
                          .map((v) => Card(
                                child: ListTile(
                                  leading: const Icon(Icons.directions_car),
                                  title: Text(v.makeModel),
                                  subtitle: Text([
                                    '${v.type} · ${v.seats} seats · ${v.plateNumber ?? ''}',
                                    if (v.forRent) '${'rent_per_day'.tr}: ${Fmt.pkr(v.rentPerDay!)}',
                                  ].join('\n')),
                                  isThreeLine: v.forRent,
                                  onTap: () => _vehicleForm(v),
                                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                                    if (v.status != null) StatusChip(v.status!),
                                    PopupMenuButton<String>(
                                      onSelected: (a) => a == 'edit' ? _vehicleForm(v) : _confirmDeleteVehicle(v),
                                      itemBuilder: (_) => [
                                        PopupMenuItem(value: 'edit', child: Text('edit'.tr)),
                                        PopupMenuItem(value: 'delete', child: Text('delete'.tr)),
                                      ],
                                    ),
                                  ]),
                                ),
                              ))
                          .toList(),
                    ),
            ),
            Scaffold(
              floatingActionButton: FloatingActionButton(onPressed: _routeDialog, child: const Icon(Icons.add_road)),
              body: controller.routes.isEmpty
                  ? const EmptyView(message: 'No fixed routes yet', icon: Icons.alt_route)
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
