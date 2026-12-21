import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_client.dart';
import 'package:skardu_travel/core/utils/photo_upload.dart';
import 'package:skardu_travel/core/utils/validators.dart';
import 'package:skardu_travel/core/widgets/photo_strip.dart';
import 'package:skardu_travel/features/rides/data/models/ride_models.dart';
import 'package:skardu_travel/features/rides/domain/entities/ride.dart';

/// Arguments for [VehicleFormPage] when opened from the admin panel.
class VehicleFormArgs {
  final Vehicle? vehicle;
  final bool admin;
  const VehicleFormArgs({this.vehicle, this.admin = false});
}

/// Add / edit a vehicle, including the car-rental fields. Shared by driver mode and the admin panel.
/// It does not save by itself: it returns the request body with `Get.back(result: body)`.
class VehicleFormPage extends StatefulWidget {
  const VehicleFormPage({super.key});

  @override
  State<VehicleFormPage> createState() => _VehicleFormPageState();
}

class _VehicleFormPageState extends State<VehicleFormPage> {
  static Vehicle? _vehicleOf(Object? a) => a is Vehicle ? a : (a is VehicleFormArgs ? a.vehicle : null);
  late final Object? _arg = Get.arguments;
  late final Vehicle? v = _vehicleOf(_arg);
  late final bool admin = switch (_arg) { VehicleFormArgs(:final admin) => admin, _ => false };
  final _form = GlobalKey<FormState>();
  late final _model = TextEditingController(text: v?.makeModel ?? '');
  late final _plate = TextEditingController(text: v?.plateNumber ?? '');
  late final _seats = TextEditingController(text: '${v?.seats ?? 4}');
  late final _rent = TextEditingController(text: v?.rentPerDay?.toStringAsFixed(0) ?? '');
  late final _city = TextEditingController(text: v?.city ?? '');
  late final _desc = TextEditingController(text: v?.description ?? '');
  late final _ownerId = TextEditingController(text: v?.driverId?.toString() ?? '');
  late String _type = types.contains(v?.type) ? v!.type : 'car';
  late bool _forRent = v?.forRent ?? false;
  late bool _withDriver = v?.withDriver ?? true;
  late bool _selfDrive = v?.selfDrive ?? false;
  late bool _fuel = v?.fuelIncluded ?? false;
  late final Set<String> _features = {...?v?.features};
  late final List<String> _photos = [...?v?.photos];
  bool _uploading = false;
  bool _approved = true;

  static const types = ['car', 'jeep', '4x4', 'coaster', 'van', 'bike'];
  static const featureOptions = ['ac', '4wd', 'roof_rack', 'music', 'heater', 'child_seat', 'luggage_space'];

  @override
  void dispose() {
    for (final t in [_model, _plate, _seats, _rent, _city, _desc, _ownerId]) {
      t.dispose();
    }
    super.dispose();
  }

  Future<void> _addPhotos() async {
    setState(() => _uploading = true);
    final urls = await PhotoUpload.pickAndUpload(Get.find<ApiClient>());
    if (!mounted) return;
    setState(() {
      _uploading = false;
      _photos.addAll(urls);
    });
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    if (_forRent && !_withDriver && !_selfDrive) {
      Get.snackbar('rent_a_car'.tr, 'Choose with driver, self-drive or both');
      return;
    }
    final vehicle = Vehicle(
      id: v?.id ?? 0,
      type: _type,
      makeModel: _model.text.trim(),
      plateNumber: _plate.text.trim(),
      seats: int.tryParse(_seats.text.trim()) ?? 4,
      photos: _photos,
      documents: v?.documents ?? const [],
      rentPerDay: _forRent ? double.tryParse(_rent.text.trim()) : null,
      withDriver: _withDriver,
      selfDrive: _selfDrive,
      fuelIncluded: _fuel,
      city: _city.text.trim().isEmpty ? null : _city.text.trim(),
      features: _features.toList(),
      description: _desc.text.trim().isEmpty ? null : _desc.text.trim(),
    );
    final body = VehicleModel.body(vehicle);
    final old = v;
    if (old != null) {
      // Changing plate / type / documents sends a partner's vehicle back for review,
      // so only send them when they really changed.
      body.remove('documents');
      if (old.plateNumber == vehicle.plateNumber) body.remove('plate_number');
      if (old.type == vehicle.type) body.remove('type');
    }
    if (admin && v == null) {
      final owner = int.tryParse(_ownerId.text.trim());
      if (owner != null) body['driver_id'] = owner;
      body['approved'] = _approved;
    }
    Get.back(result: body);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(v == null ? 'add_vehicle'.tr : 'edit_vehicle'.tr)),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Wrap(spacing: 6, children: [
            for (final t in types) ChoiceChip(label: Text(t), selected: _type == t, onSelected: (_) => setState(() => _type = t)),
          ]),
          const SizedBox(height: 8),
          TextFormField(controller: _model, decoration: const InputDecoration(labelText: 'Make & model (e.g. Toyota Prado)'), validator: (s) => Validators.required(s, 'Make & model')),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: TextFormField(controller: _plate, decoration: const InputDecoration(labelText: 'Plate number'), validator: (s) => Validators.required(s, 'Plate number'))),
            const SizedBox(width: 8),
            SizedBox(width: 100, child: TextFormField(controller: _seats, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Seats'), validator: Validators.positiveNumber)),
          ]),
          const SizedBox(height: 12),
          TextFormField(controller: _city, decoration: InputDecoration(labelText: 'city'.tr, hintText: 'Skardu')),
          const SizedBox(height: 12),
          TextFormField(controller: _desc, maxLines: 3, decoration: InputDecoration(labelText: 'description'.tr)),
          const SizedBox(height: 12),
          Text('photos'.tr),
          const SizedBox(height: 6),
          PhotoStrip(photos: _photos, uploading: _uploading, onAdd: _addPhotos, onRemove: (p) => setState(() => _photos.remove(p))),
          const Divider(height: 32),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('available_for_rent'.tr),
            subtitle: Text('rent_hint'.tr),
            value: _forRent,
            onChanged: (x) => setState(() => _forRent = x),
          ),
          if (_forRent) ...[
            TextFormField(
              controller: _rent,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: '${'rent_per_day'.tr} (Rs)'),
              validator: Validators.positiveNumber,
            ),
            CheckboxListTile(contentPadding: EdgeInsets.zero, title: Text('with_driver'.tr), value: _withDriver, onChanged: (x) => setState(() => _withDriver = x ?? false)),
            CheckboxListTile(contentPadding: EdgeInsets.zero, title: Text('self_drive'.tr), value: _selfDrive, onChanged: (x) => setState(() => _selfDrive = x ?? false)),
            CheckboxListTile(contentPadding: EdgeInsets.zero, title: Text('fuel_included'.tr), value: _fuel, onChanged: (x) => setState(() => _fuel = x ?? false)),
            Text('features'.tr),
            Wrap(spacing: 6, children: featureOptions
                .map((f) => FilterChip(
                      label: Text(f.replaceAll('_', ' ')),
                      selected: _features.contains(f),
                      onSelected: (x) => setState(() => x ? _features.add(f) : _features.remove(f)),
                    ))
                .toList()),
          ],
          if (admin && v == null) ...[
            const Divider(height: 32),
            TextFormField(controller: _ownerId, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'owner_user_id'.tr, helperText: 'owner_hint'.tr)),
            SwitchListTile(contentPadding: EdgeInsets.zero, title: Text('approve_now'.tr), value: _approved, onChanged: (x) => setState(() => _approved = x)),
          ],
          const SizedBox(height: 20),
          FilledButton(onPressed: _save, child: Text('save'.tr)),
          if (v == null && !admin)
            Padding(padding: const EdgeInsets.only(top: 8), child: Text('vehicle_review_note'.tr, style: Theme.of(context).textTheme.bodySmall)),
        ]),
      ),
    );
  }
}
