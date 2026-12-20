import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/constants/app_strings.dart';
import 'package:skardu_travel/core/utils/validators.dart';

import '../controllers/auth_controller.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _contact = TextEditingController();
  final _password = TextEditingController();
  final _referral = TextEditingController();
  final c = Get.find<AuthController>();

  @override
  void dispose() {
    _name.dispose();
    _contact.dispose();
    _password.dispose();
    _referral.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    c.register(fullName: _name.text, emailOrPhone: _contact.text, password: _password.text, referralCode: _referral.text);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.register)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _form,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Full name', prefixIcon: Icon(Icons.badge_outlined)),
              validator: (v) => Validators.required(v, 'Name'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _contact,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                  labelText: 'Email or phone', prefixIcon: Icon(Icons.alternate_email), hintText: 'you@mail.com or 03xx...'),
              validator: (v) => Validators.required(v, 'Email or phone'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _password,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password', prefixIcon: Icon(Icons.lock_outline)),
              validator: Validators.password,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _referral,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(labelText: 'Referral code (optional)', prefixIcon: Icon(Icons.card_giftcard)),
            ),
            const SizedBox(height: 20),
            Text('I am joining as', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Obx(() => Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: AuthController.roles.entries
                      .map((e) => ChoiceChip(
                            label: Text(e.value),
                            selected: c.role.value == e.key,
                            onSelected: (_) => c.role.value = e.key,
                          ))
                      .toList(),
                )),
            const SizedBox(height: 8),
            Obx(() => c.role.value == 'user'
                ? const SizedBox.shrink()
                : Text('Partner accounts are reviewed before they appear to travelers.',
                    style: Theme.of(context).textTheme.bodySmall)),
            const SizedBox(height: 12),
            Obx(() => c.error.value == null
                ? const SizedBox.shrink()
                : Text(c.error.value!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
            const SizedBox(height: 12),
            Obx(() => FilledButton(
                  onPressed: c.loading.value ? null : _submit,
                  child: c.loading.value
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text(AppStrings.register),
                )),
          ]),
        ),
      ),
    );
  }
}
