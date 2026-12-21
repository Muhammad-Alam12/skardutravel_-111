import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/utils/validators.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';
import 'package:skardu_travel/features/hotels/domain/entities/hotel.dart';

import '../controllers/host_hotels_controller.dart';

/// Rooms of one hotel (argument: hotel id): add room, delete, block dates.
class HostRoomsPage extends GetView<HostHotelsController> {
  const HostRoomsPage({super.key});

  int get hotelId => Get.arguments is int ? Get.arguments as int : 0;

  void _addRoom(BuildContext context) {
    final form = GlobalKey<FormState>();
    final name = TextEditingController();
    final capacity = TextEditingController(text: '2');
    final quantity = TextEditingController(text: '1');
    final price = TextEditingController();
    final peak = TextEditingController();
    Get.dialog(AlertDialog(
      title: const Text('Add room type'),
      content: Form(
        key: form,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextFormField(controller: name, decoration: const InputDecoration(labelText: 'Name (e.g. Deluxe double)'), validator: (v) => Validators.required(v, 'Name')),
            const SizedBox(height: 8),
            TextFormField(controller: capacity, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Sleeps'), validator: Validators.positiveNumber),
            const SizedBox(height: 8),
            TextFormField(controller: quantity, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Number of rooms'), validator: Validators.positiveNumber),
            const SizedBox(height: 8),
            TextFormField(controller: price, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Price per night (Rs)'), validator: Validators.positiveNumber),
            const SizedBox(height: 8),
            TextFormField(controller: peak, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Peak season price (optional)')),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: Get.back, child: Text('cancel'.tr)),
        FilledButton(
          onPressed: () async {
            if (!form.currentState!.validate()) return;
            final ok = await controller.addRoom(hotelId, {
              'name': name.text.trim(),
              'capacity': int.parse(capacity.text.trim()),
              'quantity': int.parse(quantity.text.trim()),
              'price_per_night': double.parse(price.text.trim()),
              if (double.tryParse(peak.text.trim()) != null) 'peak_price_per_night': double.parse(peak.text.trim()),
            });
            if (ok) Get.back();
          },
          child: Text('save'.tr),
        ),
      ],
    ));
  }

  Future<void> _block(BuildContext context, Room room) async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
      helpText: 'Block dates for ${room.name}',
    );
    if (range == null) return;
    final count = (room.quantity).obs;
    await Get.dialog(AlertDialog(
      title: const Text('How many rooms to block?'),
      content: Obx(() => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton(onPressed: () => count.value = (count.value - 1).clamp(1, room.quantity), icon: const Icon(Icons.remove)),
            Text('${count.value} of ${room.quantity}'),
            IconButton(onPressed: () => count.value = (count.value + 1).clamp(1, room.quantity), icon: const Icon(Icons.add)),
          ])),
      actions: [
        TextButton(onPressed: Get.back, child: Text('cancel'.tr)),
        FilledButton(
          onPressed: () async {
            final ok = await controller.blockDates(room, range.start, range.end, count.value);
            if (ok) Get.back();
          },
          child: Text('${Fmt.date(range.start)} → ${Fmt.date(range.end)}'),
        ),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Obx(() => Text(controller.byId(hotelId)?.name ?? 'Rooms'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addRoom(context),
        icon: const Icon(Icons.add),
        label: const Text('Add room'),
      ),
      body: Obx(() {
        final h = controller.byId(hotelId);
        if (h == null) return controller.loading.value ? const LoadingView() : const EmptyView(message: 'Hotel not found');
        if (h.rooms.isEmpty) {
          return EmptyView(
            message: 'No rooms yet. Add a room type with its price.',
            icon: Icons.bed_outlined,
            actionLabel: 'add_room'.tr,
            onAction: () => _addRoom(context),
          );
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
          children: h.rooms
              .map((r) => Card(
                    child: ListTile(
                      onTap: () => Get.toNamed(Routes.roomCalendar, arguments: r),
                      leading: const CircleAvatar(child: Icon(Icons.bed_outlined)),
                      title: Text(r.name),
                      subtitle: Text('${r.quantity} room(s) · sleeps ${r.capacity} · ${Fmt.pkr(r.pricePerNight)}/night'
                          '${r.peakPricePerNight != null ? ' · peak ${Fmt.pkr(r.peakPricePerNight!)}' : ''}'),
                      trailing: PopupMenuButton<String>(
                        onSelected: (v) {
                          if (v == 'calendar') Get.toNamed(Routes.roomCalendar, arguments: r);
                          if (v == 'block') _block(context, r);
                          if (v == 'delete') controller.deleteRoom(r);
                        },
                        itemBuilder: (_) => [
                          PopupMenuItem(value: 'calendar', child: Text('room_calendar'.tr)),
                          const PopupMenuItem(value: 'block', child: Text('Block a date range')),
                          const PopupMenuItem(value: 'delete', child: Text('Delete')),
                        ],
                      ),
                    ),
                  ))
              .toList(),
        );
      }),
    );
  }
}
