import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/utils/json.dart';
import 'package:skardu_travel/core/widgets/app_network_image.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';
import 'package:skardu_travel/features/hotels/data/models/hotel_model.dart';
import 'package:skardu_travel/features/hotels/domain/entities/hotel.dart';
import 'package:skardu_travel/features/offers/data/models/offer_model.dart';
import 'package:skardu_travel/features/partner/presentation/controllers/editors.dart';
import 'package:skardu_travel/features/places/data/models/place_model.dart';
import 'package:skardu_travel/features/rentals/presentation/pages/vehicle_form_page.dart';
import 'package:skardu_travel/features/rides/data/models/ride_models.dart';
import 'package:skardu_travel/features/tours/data/models/tour_model.dart';
import 'package:skardu_travel/features/tours/domain/entities/tour.dart';

import '../../domain/entities/admin_entities.dart';
import '../controllers/admin_controllers.dart';

/// Every hotel, vehicle, tour, place, route, offer and room — including pending and rejected ones.
class AdminManagePage extends GetView<AdminManageController> {
  const AdminManagePage({super.key});

  Future<void> _create(BuildContext context) async {
    switch (controller.kind.value) {
      case 'hotels':
        await Get.toNamed(Routes.hotelForm, arguments: const AdminFormArgs<Hotel>());
      case 'vehicles':
        final body = await Get.toNamed(Routes.vehicleForm, arguments: const VehicleFormArgs(admin: true));
        if (body is Map<String, dynamic>) await controller.saveVehicle(body);
      case 'tours':
        await Get.toNamed(Routes.tourForm, arguments: const AdminFormArgs<Tour>());
      case 'places':
        await Get.toNamed(Routes.addPlace);
      case 'routes':
        await _routeDialog();
      case 'offers':
        await Get.toNamed(Routes.offerForm);
      case 'rooms':
        Get.snackbar('rooms'.tr, 'Open a hotel in the Hotels list and choose "Add room".');
        return;
    }
    controller.load();
  }

  Future<void> _edit(AdminItem item) async {
    final raw = item.raw;
    switch (item.kind) {
      case 'hotels':
        await Get.toNamed(Routes.hotelForm, arguments: AdminFormArgs<Hotel>(HotelModel.fromJson(raw)));
      case 'vehicles':
        final body = await Get.toNamed(Routes.vehicleForm, arguments: VehicleFormArgs(vehicle: VehicleModel.fromJson(raw), admin: true));
        if (body is Map<String, dynamic>) await controller.saveVehicle(body, id: item.id);
      case 'tours':
        await Get.toNamed(Routes.tourForm, arguments: AdminFormArgs<Tour>(TourModel.fromJson(raw)));
      case 'places':
        await Get.toNamed(Routes.addPlace, arguments: PlaceModel.fromJson(raw));
      case 'offers':
        await Get.toNamed(Routes.offerForm, arguments: OfferModel.fromJson(raw));
      case 'rooms':
        await _roomDialog(hotelId: asInt(raw['hotel_id']), room: raw);
        return;
      default:
        return;
    }
    controller.load();
  }

  void _confirmDelete(AdminItem item) => Get.dialog(AlertDialog(
        title: Text('delete'.tr),
        content: Text('Delete "${item.title}"? Old bookings stay readable.'),
        actions: [
          TextButton(onPressed: Get.back, child: Text('cancel'.tr)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Get.back();
              controller.delete(item);
            },
            child: Text('delete'.tr),
          ),
        ],
      ));

  Future<void> _roomDialog({required int hotelId, Map<String, dynamic>? room}) async {
    final name = TextEditingController(text: asString(room?['name']));
    final cap = TextEditingController(text: '${asInt(room?['capacity'], 2)}');
    final qty = TextEditingController(text: '${asInt(room?['quantity'], 1)}');
    final price = TextEditingController(text: room == null ? '' : asDouble(room['price_per_night']).toStringAsFixed(0));
    final peak = TextEditingController(text: asDoubleOrNull(room?['peak_price_per_night'])?.toStringAsFixed(0) ?? '');
    await Get.dialog(AlertDialog(
      title: Text(room == null ? 'add_room'.tr : 'edit_room'.tr),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, decoration: InputDecoration(labelText: 'name'.tr)),
          TextField(controller: cap, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Sleeps')),
          TextField(controller: qty, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'How many rooms')),
          TextField(controller: price, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Price per night (Rs)')),
          TextField(controller: peak, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Peak price Jun-Aug (optional)')),
        ]),
      ),
      actions: [
        TextButton(onPressed: Get.back, child: Text('cancel'.tr)),
        FilledButton(
          onPressed: () async {
            final p = double.tryParse(price.text.trim());
            if (name.text.trim().isEmpty || p == null || p <= 0) return;
            final body = {
              'name': name.text.trim(),
              'capacity': int.tryParse(cap.text.trim()) ?? 2,
              'quantity': int.tryParse(qty.text.trim()) ?? 1,
              'price_per_night': p,
              'peak_price_per_night': double.tryParse(peak.text.trim()),
            };
            final ok = room == null ? await controller.addRoom(hotelId, body) : await controller.updateRoom(asInt(room['id']), body);
            if (ok) Get.back();
          },
          child: Text('save'.tr),
        ),
      ],
    ));
  }

  Future<void> _routeDialog() async {
    final vehicles = await controller.vehiclesForRoutes();
    if (vehicles.isEmpty) {
      Get.snackbar('kind_routes'.tr, 'Add a vehicle first.');
      return;
    }
    final from = TextEditingController();
    final to = TextEditingController();
    final fare = TextEditingController();
    final notes = TextEditingController();
    final vehicleId = vehicles.first.id.obs;
    await Get.dialog(AlertDialog(
      title: Text('add_route'.tr),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Obx(() => DropdownButton<int>(
                isExpanded: true,
                value: vehicleId.value,
                items: vehicles.map((v) => DropdownMenuItem(value: v.id, child: Text('${v.title} · ${v.subtitle}', overflow: TextOverflow.ellipsis))).toList(),
                onChanged: (v) => vehicleId.value = v ?? vehicleId.value,
              )),
          TextField(controller: from, decoration: const InputDecoration(labelText: 'From (e.g. Skardu)')),
          TextField(controller: to, decoration: const InputDecoration(labelText: 'To (e.g. Deosai)')),
          TextField(controller: fare, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Fare (Rs)')),
          TextField(controller: notes, decoration: const InputDecoration(labelText: 'Notes')),
        ]),
      ),
      actions: [
        TextButton(onPressed: Get.back, child: Text('cancel'.tr)),
        FilledButton(
          onPressed: () async {
            final f = double.tryParse(fare.text.trim());
            if (from.text.trim().isEmpty || to.text.trim().isEmpty || f == null || f <= 0) return;
            final ok = await controller.createRoute({
              'vehicle_id': vehicleId.value,
              'from_name': from.text.trim(),
              'to_name': to.text.trim(),
              'fare': f,
              'notes': notes.text.trim(),
            });
            if (ok) Get.back();
          },
          child: Text('save'.tr),
        ),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('manage_listings'.tr)),
      floatingActionButton: Obx(() => controller.kind.value == 'rooms'
          ? const SizedBox.shrink()
          : FloatingActionButton.extended(onPressed: () => _create(context), icon: const Icon(Icons.add), label: Text('add'.tr))),
      body: Column(children: [
        SizedBox(
          height: 52,
          child: Obx(() => ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                children: AdminKinds.managed
                    .map((k) => Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(label: Text('kind_$k'.tr), selected: controller.kind.value == k, onSelected: (_) => controller.setKind(k)),
                        ))
                    .toList(),
              )),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: TextField(
            decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: 'search'.tr, isDense: true),
            onChanged: (v) => controller.query.value = v,
          ),
        ),
        Expanded(
          child: Obx(() {
            if (controller.loading.value && controller.items.isEmpty) return const LoadingView();
            if (controller.error.value != null && controller.items.isEmpty) {
              return ErrorView(message: controller.error.value!, onRetry: controller.load);
            }
            if (controller.items.isEmpty) return EmptyView(message: 'nothing_here'.tr);
            return RefreshIndicator(
              onRefresh: () => ApiCache.forceNetwork(controller.load),
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
                itemCount: controller.items.length,
                itemBuilder: (_, i) {
                  final item = controller.items[i];
                  final canEdit = item.kind != 'routes';
                  return Card(
                    child: ListTile(
                      leading: item.image == null ? CircleAvatar(child: Text('#${item.id}', style: const TextStyle(fontSize: 11))) : AppNetworkImage(item.image, width: 48, height: 48),
                      title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text(item.subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
                      onTap: canEdit ? () => _edit(item) : null,
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        if (item.status != null) StatusChip(item.status!),
                        PopupMenuButton<String>(
                          onSelected: (a) {
                            if (a == 'edit') _edit(item);
                            if (a == 'room') _roomDialog(hotelId: item.id);
                            if (a == 'delete') _confirmDelete(item);
                          },
                          itemBuilder: (_) => [
                            if (canEdit) PopupMenuItem(value: 'edit', child: Text('edit'.tr)),
                            if (item.kind == 'hotels') PopupMenuItem(value: 'room', child: Text('add_room'.tr)),
                            PopupMenuItem(value: 'delete', child: Text('delete'.tr)),
                          ],
                        ),
                      ]),
                    ),
                  );
                },
              ),
            );
          }),
        ),
      ]),
    );
  }
}
