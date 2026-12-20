import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/features/map/domain/entities/map_entities.dart';

import '../controllers/create_ride_controller.dart';

class CreateRidePage extends StatefulWidget {
  const CreateRidePage({super.key});

  @override
  State<CreateRidePage> createState() => _CreateRidePageState();
}

class _CreateRidePageState extends State<CreateRidePage> {
  final c = Get.find<CreateRideController>();
  final _pickup = TextEditingController();
  final _drop = TextEditingController();
  final _fare = TextEditingController();
  bool _editingPickup = false;

  @override
  void dispose() {
    _pickup.dispose();
    _drop.dispose();
    _fare.dispose();
    super.dispose();
  }

  void _choose(GeoPoint p) {
    if (_editingPickup) {
      c.pickup.value = p;
      _pickup.text = p.name;
    } else {
      c.drop.value = p;
      _drop.text = p.name;
    }
    c.suggestions.clear();
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Request a ride')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(
          controller: _pickup,
          decoration: InputDecoration(
            labelText: 'Pickup',
            prefixIcon: const Icon(Icons.trip_origin),
            suffixIcon: IconButton(
              icon: const Icon(Icons.my_location),
              onPressed: () async {
                await c.useMyLocation();
                if (c.pickup.value != null) _pickup.text = c.pickup.value!.name;
              },
            ),
          ),
          onTap: () => _editingPickup = true,
          onChanged: (v) {
            _editingPickup = true;
            c.searchPlace(v);
          },
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _drop,
          decoration: const InputDecoration(labelText: 'Drop-off', prefixIcon: Icon(Icons.place)),
          onTap: () => _editingPickup = false,
          onChanged: (v) {
            _editingPickup = false;
            c.searchPlace(v);
          },
        ),
        Obx(() => Column(
              children: c.suggestions
                  .map((s) => ListTile(
                        dense: true,
                        leading: const Icon(Icons.location_on_outlined),
                        title: Text(s.name),
                        onTap: () => _choose(s),
                      ))
                  .toList(),
            )),
        const SizedBox(height: 16),
        const Text('Vehicle'),
        Obx(() => Wrap(
              spacing: 8,
              children: CreateRideController.vehicleTypes
                  .map((v) => ChoiceChip(label: Text(v), selected: c.vehicleType.value == v, onSelected: (_) => c.vehicleType.value = v))
                  .toList(),
            )),
        Row(children: [
          const Text('Passengers'),
          const Spacer(),
          IconButton(onPressed: () => c.passengers.value = (c.passengers.value - 1).clamp(1, 20), icon: const Icon(Icons.remove_circle_outline)),
          Obx(() => Text('${c.passengers.value}')),
          IconButton(onPressed: () => c.passengers.value = (c.passengers.value + 1).clamp(1, 20), icon: const Icon(Icons.add_circle_outline)),
        ]),
        Obx(() => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.schedule),
              title: Text(c.departAt.value == null ? 'Leave now' : 'Leave ${Fmt.dateTime(c.departAt.value)}'),
              trailing: const Icon(Icons.edit),
              onTap: () async {
                final now = DateTime.now();
                final d = await showDatePicker(context: context, firstDate: now, lastDate: now.add(const Duration(days: 60)), initialDate: now);
                if (d == null || !context.mounted) return;
                final t = await showTimePicker(context: context, initialTime: TimeOfDay.now());
                if (t == null) return;
                c.departAt.value = DateTime(d.year, d.month, d.day, t.hour, t.minute);
              },
            )),
        const SizedBox(height: 8),
        TextField(
          controller: _fare,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Your fare offer (Rs)', prefixIcon: Icon(Icons.payments_outlined)),
        ),
        const SizedBox(height: 4),
        Text('Drivers can accept your fare or send a counter offer.', style: Theme.of(context).textTheme.bodySmall),
      ]),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Obx(() => FilledButton(
                onPressed: c.submitting.value ? null : () => c.submit(double.tryParse(_fare.text) ?? 0),
                child: const Text('Find drivers'),
              )),
        ),
      ),
    );
  }
}
