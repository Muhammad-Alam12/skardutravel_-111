import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:skardu_travel/core/network/api_client.dart';
import 'package:skardu_travel/core/utils/validators.dart';
import 'package:skardu_travel/core/widgets/snack.dart';

import '../controllers/profile_controller.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final c = Get.find<ProfileController>();
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: c.user.value?.fullName ?? '');
  late final _phone = TextEditingController(text: c.user.value?.phone ?? '');
  late final _nationality = TextEditingController(text: c.user.value?.nationality ?? '');
  late final _cnic = TextEditingController(text: c.user.value?.cnicOrPassport ?? '');
  late final _emergency = TextEditingController(text: c.user.value?.emergencyContact ?? '');
  late final _payout = TextEditingController(text: c.user.value?.payoutAccount ?? '');
  String? _avatarUrl;
  bool _uploading = false;

  @override
  void dispose() {
    for (final t in [_name, _phone, _nationality, _cnic, _emergency, _payout]) {
      t.dispose();
    }
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 70, maxWidth: 800);
    if (x == null) return;
    setState(() => _uploading = true);
    try {
      final url = await Get.find<ApiClient>().upload(File(x.path));
      setState(() => _avatarUrl = url);
    } catch (e) {
      Snack.error('Upload failed');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final ok = await c.save({
      'full_name': _name.text.trim(),
      'phone': _phone.text.trim(),
      'nationality': _nationality.text.trim(),
      'cnic_or_passport': _cnic.text.trim(),
      'emergency_contact': _emergency.text.trim(),
      if (c.user.value?.isPartner ?? false) 'payout_account': _payout.text.trim(),
      if (_avatarUrl != null) 'avatar_url': _avatarUrl,
    });
    if (ok) Get.back();
  }

  @override
  Widget build(BuildContext context) {
    final isPartner = c.user.value?.isPartner ?? false;
    return Scaffold(
      appBar: AppBar(title: Text('edit_profile'.tr)),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Center(
            child: TextButton.icon(
              onPressed: _uploading ? null : _pickAvatar,
              icon: _uploading
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : Icon(_avatarUrl == null ? Icons.add_a_photo_outlined : Icons.check_circle, color: _avatarUrl == null ? null : Colors.green),
              label: const Text('Change photo'),
            ),
          ),
          TextFormField(controller: _name, decoration: const InputDecoration(labelText: 'Full name'), validator: (v) => Validators.required(v, 'Name')),
          const SizedBox(height: 12),
          TextFormField(controller: _phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone')),
          const SizedBox(height: 12),
          TextFormField(controller: _nationality, decoration: const InputDecoration(labelText: 'Nationality')),
          const SizedBox(height: 12),
          TextFormField(controller: _cnic, decoration: const InputDecoration(labelText: 'CNIC / passport number')),
          const SizedBox(height: 12),
          TextFormField(
            controller: _emergency,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Emergency contact (name & phone)'),
          ),
          if (isPartner) ...[
            const SizedBox(height: 12),
            TextFormField(controller: _payout, decoration: const InputDecoration(labelText: 'Payout account (JazzCash / bank)')),
          ],
          const SizedBox(height: 20),
          Obx(() => FilledButton(onPressed: c.saving.value ? null : _save, child: Text('save'.tr))),
        ]),
      ),
    );
  }
}
