import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/utils/location.dart';
import 'package:skardu_travel/core/utils/validators.dart';
import 'package:skardu_travel/core/widgets/app_network_image.dart';
import 'package:skardu_travel/features/hotels/domain/entities/hotel.dart';

import '../controllers/editors.dart';
import '../controllers/host_hotels_controller.dart';
import '../widgets/priced_options_editor.dart';

/// Create or edit a hotel. Argument: the [Hotel] to edit, or nothing for a new one.
/// The admin panel opens it with [AdminFormArgs] and its own [HotelEditor].
class HotelFormPage extends StatefulWidget {
  const HotelFormPage({super.key});

  @override
  State<HotelFormPage> createState() => _HotelFormPageState();
}

class _HotelFormPageState extends State<HotelFormPage> {
  final Object? _arg = Get.arguments;
  late final HotelEditor c =
      isAdminArgs(_arg) ? Get.find<HotelEditor>(tag: adminEditorTag) : Get.find<HostHotelsController>();
  late final Hotel? hotel = hotelFromArgs(_arg);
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
  late final _checkIn = TextEditingController(text: hotel?.checkInTime ?? '14:00');
  late final _checkOut = TextEditingController(text: hotel?.checkOutTime ?? '12:00');
  late final _policies = TextEditingController(text: hotel?.policies ?? '');
  late final _whatsapp = TextEditingController(text: hotel?.whatsapp ?? '');
  late final _email = TextEditingController(text: hotel?.email ?? '');
  late final _website = TextEditingController(text: hotel?.website ?? '');
  late final _ownerId = TextEditingController();
  late List<PricedOption> _meals = [...?hotel?.mealPlans];
  late List<PricedOption> _services = [...?hotel?.extraServices];
  bool _approved = true;

  static const types = ['hotel', 'guesthouse', 'camp', 'homestay', 'resort'];
  static const amenities = ['wifi', 'parking', 'heating', 'hot_water', 'restaurant', 'generator', 'lake_view', 'family_rooms'];

  @override
  void dispose() {
    for (final t in [_name, _desc, _address, _city, _phone, _lat, _lng, _cancelHours, _checkIn, _checkOut, _policies, _whatsapp, _email, _website, _ownerId]) {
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

  static String? _opt(TextEditingController t) => t.text.trim().isEmpty ? null : t.text.trim();

  Future<void> _pickTime(TextEditingController t) async {
    final parts = t.text.split(':');
    final initial = TimeOfDay(hour: int.tryParse(parts.first) ?? 12, minute: parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0);
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null) {
      setState(() => t.text = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}');
    }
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
      'check_in_time': _opt(_checkIn),
      'check_out_time': _opt(_checkOut),
      'policies': _opt(_policies),
      'meal_plans': _meals.map((o) => o.toJson()).toList(),
      'extra_services': _services.map((o) => o.toJson()).toList(),
      'whatsapp': _opt(_whatsapp),
      'email': _opt(_email),
      'website': _opt(_website),
      if (c.isAdmin && hotel == null) ...{
        if (int.tryParse(_ownerId.text.trim()) != null) 'owner_id': int.parse(_ownerId.text.trim()),
        'approved': _approved,
      },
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
          Row(children: [
            Expanded(
              child: TextFormField(
                controller: _checkIn,
                readOnly: true,
                onTap: () => _pickTime(_checkIn),
                decoration: InputDecoration(labelText: 'check_in_time'.tr, suffixIcon: const Icon(Icons.schedule)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextFormField(
                controller: _checkOut,
                readOnly: true,
                onTap: () => _pickTime(_checkOut),
                decoration: InputDecoration(labelText: 'check_out_time'.tr, suffixIcon: const Icon(Icons.schedule)),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          TextFormField(controller: _policies, maxLines: 3, decoration: InputDecoration(labelText: 'policies'.tr, hintText: 'No smoking, pets allowed, ID required...')),
          const SizedBox(height: 12),
          TextFormField(controller: _whatsapp, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'WhatsApp', hintText: '0300 1234567')),
          const SizedBox(height: 12),
          TextFormField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: InputDecoration(labelText: 'email'.tr)),
          const SizedBox(height: 12),
          TextFormField(controller: _website, keyboardType: TextInputType.url, decoration: InputDecoration(labelText: 'website'.tr)),
          const SizedBox(height: 16),
          PricedOptionsEditor(
            title: 'meal_plans'.tr,
            hint: 'Breakfast, half board, full board...',
            initial: _meals,
            onChanged: (l) => _meals = l,
          ),
          const SizedBox(height: 8),
          PricedOptionsEditor(
            title: 'extra_services'.tr,
            hint: 'Airport pickup, bonfire, jeep to Deosai...',
            initial: _services,
            onChanged: (l) => _services = l,
          ),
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
          if (c.isAdmin && hotel == null) ...[
            const SizedBox(height: 12),
            TextFormField(controller: _ownerId, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'owner_user_id'.tr, helperText: 'owner_hint'.tr)),
            SwitchListTile(contentPadding: EdgeInsets.zero, title: Text('approve_now'.tr), value: _approved, onChanged: (x) => setState(() => _approved = x)),
          ],
          const SizedBox(height: 20),
          Obx(() => FilledButton(onPressed: c.saving.value ? null : _save, child: Text('save'.tr))),
          if (hotel == null && !c.isAdmin)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('New hotels are reviewed by our team before they are shown to travelers.'),
            ),
        ]),
      ),
    );
  }
}
