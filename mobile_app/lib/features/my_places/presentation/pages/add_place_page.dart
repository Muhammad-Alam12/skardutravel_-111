import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/widgets/map_pin_picker.dart';
import 'package:skardu_travel/core/widgets/photo_strip.dart';
import 'package:skardu_travel/core/widgets/snack.dart';
import 'package:skardu_travel/features/auth/presentation/controllers/session_controller.dart';

import '../../domain/entities/new_place.dart';
import '../controllers/add_place_controller.dart';

/// Add a place (name, category, photos, map pin...). Argument: a Place to edit it instead.
class AddPlacePage extends StatefulWidget {
  const AddPlacePage({super.key});

  @override
  State<AddPlacePage> createState() => _AddPlacePageState();
}

class _AddPlacePageState extends State<AddPlacePage> {
  final c = Get.find<AddPlaceController>();
  late final _name = TextEditingController(text: c.name);
  late final _desc = TextEditingController(text: c.description);
  late final _address = TextEditingController(text: c.address);
  late final _fee = TextEditingController(text: c.entryFee);
  late final _hours = TextEditingController(text: c.openingHours);

  @override
  void dispose() {
    for (final t in [_name, _desc, _address, _fee, _hours]) {
      t.dispose();
    }
    super.dispose();
  }

  bool get _isStaff {
    if (!Get.isRegistered<SessionController>()) return false;
    final role = Get.find<SessionController>().role;
    return role == 'admin' || role == 'support';
  }

  Future<void> _save() async {
    c
      ..name = _name.text
      ..description = _desc.text
      ..address = _address.text
      ..entryFee = _fee.text
      ..openingHours = _hours.text;
    final p = await c.save();
    if (p == null) return;
    Get.back(result: p);
    Snack.ok(p.isPending ? 'place_sent_for_review'.tr : 'place_saved'.tr);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(c.isEdit ? 'edit_place'.tr : 'add_place'.tr)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(controller: _name, decoration: InputDecoration(labelText: 'place_name'.tr)),
        const SizedBox(height: 12),
        Obx(() => DropdownButtonFormField<String>(
              initialValue: c.category.value,
              decoration: InputDecoration(labelText: 'category'.tr),
              items: NewPlace.categories.map((k) => DropdownMenuItem(value: k, child: Text(k))).toList(),
              onChanged: (v) => c.category.value = v ?? 'other',
            )),
        const SizedBox(height: 12),
        TextField(controller: _desc, maxLines: 3, decoration: InputDecoration(labelText: 'description'.tr)),
        const SizedBox(height: 12),
        TextField(controller: _address, decoration: InputDecoration(labelText: 'address'.tr)),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: TextField(
              controller: _fee,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: '${'entry_fee'.tr} (Rs)', helperText: '0 = free'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _hours,
              decoration: InputDecoration(labelText: 'opening_hours'.tr, hintText: '9am - 6pm'),
            ),
          ),
        ]),
        const SizedBox(height: 16),
        Text('photos'.tr, style: t.titleSmall),
        const SizedBox(height: 6),
        Obx(() => PhotoStrip(
              photos: c.photos.toList(),
              uploading: c.uploading.value,
              onAdd: c.addPhotos,
              onRemove: c.photos.remove,
            )),
        const SizedBox(height: 16),
        Text('location_on_map'.tr, style: t.titleSmall),
        const SizedBox(height: 6),
        Obx(() => MapPinPicker(value: c.pin.value, onChanged: (ll) => c.pin.value = ll)),
        const SizedBox(height: 12),
        Obx(() => c.error.value == null
            ? const SizedBox.shrink()
            : Text(c.error.value!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
        const SizedBox(height: 8),
        Obx(() => FilledButton.icon(
              onPressed: c.saving.value ? null : _save,
              icon: c.saving.value
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.check),
              label: Text(c.isEdit ? 'save'.tr : 'submit_place'.tr),
            )),
        if (!_isStaff)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('place_review_note'.tr, style: t.bodySmall),
          ),
      ]),
    );
  }
}
