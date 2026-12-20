import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/constants/app_strings.dart';
import 'package:skardu_travel/core/utils/validators.dart';

import '../controllers/auth_controller.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _login = TextEditingController();
  final _password = TextEditingController();
  final c = Get.find<AuthController>();

  @override
  void dispose() {
    _login.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    c.login(_login.text, _password.text);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _form,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Icon(Icons.terrain_rounded, size: 64, color: Theme.of(context).colorScheme.primary),
                const SizedBox(height: 8),
                Text(AppStrings.appName,
                    textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 32),
                TextFormField(
                  controller: _login,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email or phone', prefixIcon: Icon(Icons.person_outline)),
                  validator: (v) => Validators.required(v, 'Email or phone'),
                ),
                const SizedBox(height: 12),
                Obx(() => TextFormField(
                      controller: _password,
                      obscureText: c.obscure.value,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(c.obscure.value ? Icons.visibility : Icons.visibility_off),
                          onPressed: c.obscure.toggle,
                        ),
                      ),
                      validator: Validators.password,
                      onFieldSubmitted: (_) => _submit(),
                    )),
                const SizedBox(height: 12),
                Obx(() => c.error.value == null
                    ? const SizedBox.shrink()
                    : Text(c.error.value!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
                const SizedBox(height: 12),
                Obx(() => FilledButton(
                      onPressed: c.loading.value ? null : _submit,
                      child: c.loading.value
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Text(AppStrings.login),
                    )),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Get.toNamed(Routes.register),
                  child: const Text('New here? Create an account'),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
