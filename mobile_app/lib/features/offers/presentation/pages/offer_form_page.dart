import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_client.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/utils/photo_upload.dart';
import 'package:skardu_travel/core/widgets/app_network_image.dart';

import '../../domain/entities/offer.dart';
import '../controllers/my_offers_controller.dart';

/// Create or edit an offer. Argument: the [Offer] to edit.
class OfferFormPage extends StatefulWidget {
  const OfferFormPage({super.key});

  @override
  State<OfferFormPage> createState() => _OfferFormPageState();
}

class _OfferFormPageState extends State<OfferFormPage> {
  final c = Get.find<MyOffersController>();
  final Offer? offer = Get.arguments is Offer ? Get.arguments as Offer : null;
  late final _title = TextEditingController(text: offer?.title ?? '');
  late final _desc = TextEditingController(text: offer?.description ?? '');
  late final _percent = TextEditingController(text: offer == null ? '10' : offer!.discountPercent.toStringAsFixed(0));
  late final _price = TextEditingController(text: offer?.specialPrice?.toStringAsFixed(0) ?? '');
  late String _type = offer?.targetType ?? c.targetTypes.first;
  late int? _targetId = offer?.targetId;
  late String? _image = offer?.image;
  late DateTime? _from = offer?.validFrom;
  late DateTime? _to = offer?.validTo;
  late bool _active = offer?.isActive ?? true;
  String? _error;
  bool _uploading = false;

  bool get _isEdit => offer != null;

  @override
  void initState() {
    super.initState();
    if (!_isEdit) c.loadTargets(_type);
  }

  @override
  void dispose() {
    for (final t in [_title, _desc, _percent, _price]) {
      t.dispose();
    }
    super.dispose();
  }

  Future<void> _pickImage() async {
    setState(() => _uploading = true);
    final urls = await PhotoUpload.pickAndUpload(Get.find<ApiClient>(), multiple: false);
    setState(() {
      _uploading = false;
      if (urls.isNotEmpty) _image = urls.first;
    });
  }

  Future<void> _pickDates() async {
    final now = DateTime.now();
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 1),
      lastDate: now.add(const Duration(days: 730)),
      initialDateRange: _from != null && _to != null ? DateTimeRange(start: _from!, end: _to!) : null,
    );
    if (r == null) return;
    setState(() {
      _from = r.start;
      _to = r.end;
    });
  }

  Future<void> _save() async {
    final input = OfferInput(
      targetType: _type,
      targetId: _targetId,
      title: _title.text,
      description: _desc.text,
      discountPercent: double.tryParse(_percent.text.trim()) ?? 0,
      specialPrice: double.tryParse(_price.text.trim()),
      image: _image,
      validFrom: _from,
      validTo: _to,
      isActive: _active,
    );
    final problem = await c.save(input, id: offer?.id);
    if (problem == null) {
      Get.back();
    } else {
      setState(() => _error = problem);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'edit_offer'.tr : 'new_offer'.tr)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (_isEdit)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.link),
            title: Text(offer!.targetName ?? offer!.targetType),
            subtitle: Text('offer_${offer!.targetType}'.tr),
          )
        else ...[
          DropdownButtonFormField<String>(
            initialValue: _type,
            decoration: InputDecoration(labelText: 'offer_for'.tr),
            items: c.targetTypes.map((t) => DropdownMenuItem(value: t, child: Text('offer_$t'.tr))).toList(),
            onChanged: (v) {
              setState(() {
                _type = v ?? _type;
                _targetId = null;
              });
              c.loadTargets(_type);
            },
          ),
          const SizedBox(height: 12),
          if (_type != 'general')
            Obx(() {
              if (c.targetsLoading.value) return const LinearProgressIndicator();
              if (c.targets.isEmpty) return Text('no_listings_for_offer'.tr);
              return DropdownButtonFormField<int>(
                initialValue: c.targets.any((t) => t.id == _targetId) ? _targetId : null,
                decoration: InputDecoration(labelText: 'choose_listing'.tr),
                items: c.targets.map((t) => DropdownMenuItem(value: t.id, child: Text(t.name, overflow: TextOverflow.ellipsis))).toList(),
                onChanged: (v) => setState(() => _targetId = v),
              );
            }),
        ],
        const SizedBox(height: 12),
        TextField(controller: _title, decoration: InputDecoration(labelText: 'title'.tr, hintText: '20% off in winter')),
        const SizedBox(height: 12),
        TextField(controller: _desc, maxLines: 3, decoration: InputDecoration(labelText: 'description'.tr)),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: TextField(controller: _percent, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'discount_percent'.tr)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(controller: _price, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: '${'special_price'.tr} (Rs)')),
          ),
        ]),
        const SizedBox(height: 12),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.date_range),
          title: Text('valid_dates'.tr),
          subtitle: Text(_from == null ? 'always'.tr : '${Fmt.date(_from)} → ${Fmt.date(_to)}'),
          trailing: _from == null ? const Icon(Icons.edit_calendar) : IconButton(onPressed: () => setState(() {
                    _from = null;
                    _to = null;
                  }), icon: const Icon(Icons.clear)),
          onTap: _pickDates,
        ),
        SwitchListTile(contentPadding: EdgeInsets.zero, title: Text('active'.tr), value: _active, onChanged: (v) => setState(() => _active = v)),
        Row(children: [
          if (_image != null) AppNetworkImage(_image, width: 80, height: 60),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: _uploading ? null : _pickImage,
            icon: const Icon(Icons.image_outlined),
            label: Text(_image == null ? 'add_image'.tr : 'change_image'.tr),
          ),
        ]),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
        const SizedBox(height: 16),
        Obx(() => FilledButton(onPressed: c.saving.value ? null : _save, child: Text('save'.tr))),
        const SizedBox(height: 8),
        Text('offer_auto_apply_note'.tr, style: Theme.of(context).textTheme.bodySmall),
      ]),
    );
  }
}
