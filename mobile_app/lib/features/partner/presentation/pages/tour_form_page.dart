import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/utils/validators.dart';
import 'package:skardu_travel/features/tours/domain/entities/tour.dart';

import '../controllers/editors.dart';
import '../controllers/guide_tours_controller.dart';

class TourFormPage extends StatefulWidget {
  const TourFormPage({super.key});

  @override
  State<TourFormPage> createState() => _TourFormPageState();
}

class _TourFormPageState extends State<TourFormPage> {
  final Object? _arg = Get.arguments;
  late final TourEditor c =
      isAdminArgs(_arg) ? Get.find<TourEditor>(tag: adminEditorTag) : Get.find<GuideToursController>();
  late final Tour? tour = tourFromArgs(_arg);
  late final _guideId = TextEditingController();
  bool _approved = true;
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: tour?.title ?? '');
  late final _desc = TextEditingController(text: tour?.description ?? '');
  late final _days = TextEditingController(text: '${tour?.days ?? 1}');
  late final _price = TextEditingController(text: tour == null ? '' : tour!.pricePerPerson.toStringAsFixed(0));
  late final _group = TextEditingController(text: '${tour?.maxGroup ?? 10}');
  late final _langs = TextEditingController(text: (tour?.languages ?? const ['Urdu', 'English']).join(', '));
  late String _kind = GuideToursController.kinds.contains(tour?.kind) ? tour!.kind : 'trek';
  late int? _trekId = tour?.trekId;

  @override
  void dispose() {
    for (final t in [_title, _desc, _days, _price, _group, _langs, _guideId]) {
      t.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final ok = await c.save({
      'title': _title.text.trim(),
      'kind': _kind,
      'trek_id': _trekId,
      'description': _desc.text.trim(),
      'days': int.parse(_days.text.trim()),
      'price_per_person': double.parse(_price.text.trim()),
      'max_group': int.parse(_group.text.trim()),
      'languages': _langs.text.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList(),
      if (c.isAdmin && tour == null) ...{
        if (int.tryParse(_guideId.text.trim()) != null) 'guide_id': int.parse(_guideId.text.trim()),
        'approved': _approved,
      },
    }, id: tour?.id);
    if (ok) Get.back();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tour == null ? 'Add tour' : 'Edit tour')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          TextFormField(controller: _title, decoration: const InputDecoration(labelText: 'Title'), validator: (v) => Validators.required(v, 'Title')),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _kind,
            decoration: const InputDecoration(labelText: 'Kind'),
            items: GuideToursController.kinds.map((k) => DropdownMenuItem(value: k, child: Text(k.replaceAll('_', ' ')))).toList(),
            onChanged: (v) => setState(() => _kind = v ?? 'trek'),
          ),
          const SizedBox(height: 12),
          Obx(() => DropdownButtonFormField<int?>(
                initialValue: c.treks.any((t) => t.id == _trekId) ? _trekId : null,
                decoration: const InputDecoration(labelText: 'Linked trek (optional)'),
                items: [
                  const DropdownMenuItem<int?>(value: null, child: Text('None')),
                  ...c.treks.map((t) => DropdownMenuItem<int?>(value: t.id, child: Text(t.name))),
                ],
                onChanged: (v) => setState(() => _trekId = v),
              )),
          const SizedBox(height: 12),
          TextFormField(controller: _desc, maxLines: 4, decoration: const InputDecoration(labelText: 'Description & itinerary')),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: TextFormField(controller: _days, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Days'), validator: Validators.positiveNumber)),
            const SizedBox(width: 8),
            Expanded(child: TextFormField(controller: _group, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Max group'), validator: Validators.positiveNumber)),
          ]),
          const SizedBox(height: 12),
          TextFormField(controller: _price, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Price per person (Rs)'), validator: Validators.positiveNumber),
          const SizedBox(height: 12),
          TextFormField(controller: _langs, decoration: const InputDecoration(labelText: 'Languages (comma separated)')),
          if (c.isAdmin && tour == null) ...[
            const SizedBox(height: 12),
            TextFormField(controller: _guideId, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'guide_user_id'.tr, helperText: 'owner_hint'.tr)),
            SwitchListTile(contentPadding: EdgeInsets.zero, title: Text('approve_now'.tr), value: _approved, onChanged: (x) => setState(() => _approved = x)),
          ],
          const SizedBox(height: 20),
          Obx(() => FilledButton(onPressed: c.saving.value ? null : _save, child: Text('save'.tr))),
        ]),
      ),
    );
  }
}
