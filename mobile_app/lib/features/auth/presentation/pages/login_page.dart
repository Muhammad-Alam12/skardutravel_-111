import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/app/flavor.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/constants/app_config.dart';
import 'package:skardu_travel/core/constants/app_strings.dart';
import 'package:skardu_travel/core/utils/validators.dart';
import 'package:skardu_travel/core/widgets/admin_badge.dart';
import 'package:skardu_travel/core/widgets/server_waking_banner.dart';

import '../controllers/auth_controller.dart';
import '../widgets/demo_accounts_card.dart';

/// Login for both apps. In the admin flavor it is the staff sign-in: no sign-up link,
/// admin demo accounts, and only admin / support accounts get in.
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
  final bool admin = AppFlavor.isAdmin;

  @override
  void dispose() {
    _login.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    c.login(_login.text, _password.text);
  }

  void _fill(DemoAccount a) {
    setState(() {
      _login.text = a.login;
      _password.text = a.password;
    });
    c.error.value = null;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _form,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Icon(admin ? Icons.admin_panel_settings_rounded : Icons.terrain_rounded, size: 64, color: scheme.primary),
                const SizedBox(height: 8),
                Text(AppFlavor.appName, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
                if (admin) ...[
                  const SizedBox(height: 6),
                  const Center(child: AdminBadge()),
                  const SizedBox(height: 6),
                  Text('Staff sign-in for admin and support accounts',
                      textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
                ],
                const ServerWakingBanner(),
                const SizedBox(height: 24),
                TextFormField(
                  key: const ValueKey('login_field'),
                  controller: _login,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.username, AutofillHints.email],
                  decoration: const InputDecoration(labelText: 'Email or phone', prefixIcon: Icon(Icons.person_outline)),
                  validator: (v) => Validators.required(v, 'Email or phone'),
                ),
                const SizedBox(height: 12),
                Obx(() => TextFormField(
                      key: const ValueKey('password_field'),
                      controller: _password,
                      obscureText: c.obscure.value,
                      autofillHints: const [AutofillHints.password],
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
                    : Text(c.error.value!, style: TextStyle(color: scheme.error))),
                const SizedBox(height: 12),
                Obx(() => FilledButton(
                      onPressed: c.loading.value ? null : _submit,
                      child: c.loading.value
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Text(AppStrings.login),
                    )),
                if (!admin) ...[
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => Get.toNamed(Routes.register),
                    child: const Text('New here? Create an account'),
                  ),
                ],
                DemoAccountsCard(accounts: admin ? kAdminDemoAccounts : kDemoAccounts, onPick: _fill),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
