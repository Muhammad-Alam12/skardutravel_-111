import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/utils/location.dart';
import 'package:skardu_travel/core/utils/validators.dart';
import 'package:skardu_travel/core/widgets/app_network_image.dart';
import 'package:skardu_travel/features/hotels/domain/entities/hotel.dart';

import '../controllers/host_hotels_controller.dart';

/// Create or edit a hotel. Argument: the [Hotel] to edit, or nothing for a new one.
class HotelFormPage extends StatefulWidget {
  const HotelFormPage({super.key});

  @override
  State<HotelFormPage> createState() => _HotelFormPageState();
}

class _HotelFormPageState extends State<HotelFormPage> {
  final c = Get.find<HostHotelsController>();
  final Hotel? hotel = Get.arguments is Hotel ? Get.arguments as Hotel : null;
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: hotel?.name ?? '');
  late final _desc = TextEditingController(text: hotel?.description ?? '');
  late final _address = TextEditingController(text: hotel?.address ?? '');
  late final _city = TextEditingController(text: hotel?.city ?? 'Skardu');
  late final _phone = TextEditingController(text: hotel?.phone ?? '');
  late final _lat = TextEditingController(text: hotel == null ? '' : hotel!.lat.toString());
  late final _lng = TextEditingController(text: hotel == null ? '' : hotel!.lng.toString());
  late final _cancelHours = TextEditingController(text: '${hotel?.freeCancellationHours ?? 24}');
  late String _type = hotel?.type ?? 'hotel';
  late final Set<String> _amenities = {...?hotel?.amenities};
  late final List<String> _photos = [...?hotel?.photos];

  static const types = ['hotel', 'guesthouse', 'camp', 'homestay', 'resort'];
  static const amenities = ['wifi', 'parking', 'heating', 'hot_water', 'restaurant', 'generator', 'lake_view', 'family_rooms'];

  @override
  void dispose() {
    for (final t in [_name, _desc, _address, _city, _phone, _lat, _lng, _cancelHours]) {
      t.dispose();
    }
    super.dispose();
  }

  Future<void> _useMyLocation() async {
    final p = await LocationHelper.current();
    if (p == null) return;
    setState(() {
      _lat.text = p.latitude.toStringAsFixed(6);
      _lng.text = p.longitude.toStringAsFixed(6);
    });
  }

  Future<void> _addPhoto() async {
    final url = await c.uploadPhoto();
    if (url != null) setState(() => _photos.add(url));
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final ok = await c.saveHotel({
      'name': _name.text.trim(),
      'type': _type,
      'description': _desc.text.trim(),
      'address': _address.text.trim(),
      'city': _city.text.trim(),
      'lat': double.parse(_lat.text.trim()),
      'lng': double.parse(_lng.text.trim()),
      'amenities': _amenities.toList(),
      'photos': _photos,
      'phone': _phone.text.trim(),
      'free_cancellation_hours': int.tryParse(_cancelHours.text.trim()) ?? 24,
    }, id: hotel?.id);
    if (ok) Get.back();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(hotel == null ? 'Add hotel' : 'Edit hotel')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          TextFormField(controller: _name, decoration: const InputDecoration(labelText: 'Name'), validator: (v) => Validators.required(v, 'Name')),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _type,
            decoration: const InputDecoration(labelText: 'Type'),
            items: types.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
            onChanged: (v) => setState(() => _type = v ?? 'hotel'),
          ),
          const SizedBox(height: 12),
          TextFormField(controller: _desc, maxLines: 3, decoration: const InputDecoration(labelText: 'Description')),
          const SizedBox(height: 12),
          TextFormField(controller: _address, decoration: const InputDecoration(labelText: 'Address')),
          const SizedBox(height: 12),
          TextFormField(controller: _city, decoration: const InputDecoration(labelText: 'City / valley')),
          const SizedBox(height: 12),
          TextFormField(controller: _phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Reception phone')),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: TextFormField(controller: _lat, keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true), decoration: const InputDecoration(labelText: 'Latitude'), validator: Validators.number)),
            const SizedBox(width: 8),
            Expanded(child: TextFormField(controller: _lng, keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true), decoration: const InputDecoration(labelText: 'Longitude'), validator: Validators.number)),
            IconButton(tooltip: 'Use my location', onPressed: _useMyLocation, icon: const Icon(Icons.my_location)),
          ]),
          const SizedBox(height: 12),
          TextFormField(controller: _cancelHours, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Free cancellation (hours before check-in, 0 = none)'), validator: Validators.number),
          const SizedBox(height: 12),
          const Text('Amenities'),
          Wrap(spacing: 6, children: amenities
              .map((a) => FilterChip(
                    label: Text(a.replaceAll('_', ' ')),
                    selected: _amenities.contains(a),
                    onSelected: (v) => setState(() => v ? _amenities.add(a) : _amenities.remove(a)),
                  ))
              .toList()),
          const SizedBox(height: 12),
          const Text('Photos'),
          const SizedBox(height: 6),
          SizedBox(
            height: 80,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              ..._photos.map((p) => Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: GestureDetector(
                      onLongPress: () => setState(() => _photos.remove(p)),
                      child: AppNetworkImage(p, width: 80, height: 80),
                    ),
                  )),
              OutlinedButton(onPressed: _addPhoto, child: const Icon(Icons.add_a_photo_outlined)),
            ]),
          ),
          const SizedBox(height: 20),
          Obx(() => FilledButton(onPressed: c.saving.value ? null : _save, child: Text('save'.tr))),
          if (hotel == null)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('New hotels are reviewed by our team before they are shown to travelers.'),
            ),
        ]),
      ),
    );
  }
}
