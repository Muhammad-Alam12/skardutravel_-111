import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:skardu_travel/core/utils/json.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../../domain/entities/admin_entities.dart';
import '../controllers/admin_controllers.dart';

class AdminUsersPage extends GetView<AdminUsersController> {
  const AdminUsersPage({super.key});

  void _edit(BuildContext context, AdminItem u) {
    final raw = u.raw;
    final role = asString(raw['role'], 'user').obs;
    final verification = asString(raw['verification'], 'approved').obs;
    final active = asBool(raw['is_active'], true).obs;
    Get.bottomSheet(
      Container(
        color: Theme.of(context).colorScheme.surface,
        padding: const EdgeInsets.all(16),
        child: SafeArea(
          child: Obx(() => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(u.title, style: Theme.of(context).textTheme.titleMedium),
                Text([raw['email'], raw['phone']].where((e) => e != null).join(' · ')),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: role.value,
                  decoration: InputDecoration(labelText: 'role'.tr),
                  items: AdminKinds.roles.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                  onChanged: (v) => role.value = v ?? role.value,
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: verification.value,
                  decoration: InputDecoration(labelText: 'verification'.tr),
                  items: const ['pending', 'approved', 'rejected'].map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                  onChanged: (v) => verification.value = v ?? verification.value,
                ),
                SwitchListTile(contentPadding: EdgeInsets.zero, title: Text('active'.tr), value: active.value, onChanged: (v) => active.value = v),
                Row(children: [
                  TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: Colors.red),
                    onPressed: () {
                      Get.back();
                      _confirmDelete(u);
                    },
                    icon: const Icon(Icons.delete_outline),
                    label: Text('delete'.tr),
                  ),
                  const Spacer(),
                  FilledButton(
                    onPressed: () async {
                      final body = <String, dynamic>{
                        if (role.value != raw['role']) 'role': role.value,
                        if (verification.value != raw['verification']) 'verification': verification.value,
                        if (active.value != asBool(raw['is_active'], true)) 'is_active': active.value,
                      };
                      if (body.isEmpty || await controller.updateUser(u, body)) Get.back();
                    },
                    child: Text('save'.tr),
                  ),
                ]),
              ])),
        ),
      ),
      isScrollControlled: true,
    );
  }

  void _confirmDelete(AdminItem u) => Get.dialog(AlertDialog(
        title: Text('delete'.tr),
        content: Text('Block ${u.title} and hide all their listings? Booking history is kept.'),
        actions: [
          TextButton(onPressed: Get.back, child: Text('cancel'.tr)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Get.back();
              controller.delete(u);
            },
            child: Text('delete'.tr),
          ),
        ],
      ));

  void _create() {
    final name = TextEditingController();
    final email = TextEditingController();
    final phone = TextEditingController();
    final password = TextEditingController();
    final role = 'user'.obs;
    Get.dialog(AlertDialog(
      title: Text('new_user'.tr),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, decoration: InputDecoration(labelText: 'full_name'.tr)),
          TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: InputDecoration(labelText: 'email'.tr)),
          TextField(controller: phone, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: 'phone'.tr)),
          TextField(controller: password, obscureText: true, decoration: InputDecoration(labelText: 'password'.tr)),
          Obx(() => DropdownButton<String>(
                isExpanded: true,
                value: role.value,
                items: AdminKinds.roles.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                onChanged: (v) => role.value = v ?? 'user',
              )),
        ]),
      ),
      actions: [
        TextButton(onPressed: Get.back, child: Text('cancel'.tr)),
        FilledButton(
          onPressed: () async {
            if (name.text.trim().length < 2 || password.text.length < 6) {
              Get.snackbar('new_user'.tr, 'Name and a 6+ character password are required');
              return;
            }
            if (email.text.trim().isEmpty && phone.text.trim().isEmpty) {
              Get.snackbar('new_user'.tr, 'Give an email or a phone number');
              return;
            }
            final ok = await controller.create({
              'full_name': name.text.trim(),
              if (email.text.trim().isNotEmpty) 'email': email.text.trim(),
              if (phone.text.trim().isNotEmpty) 'phone': phone.text.trim(),
              'password': password.text,
              'role': role.value,
            });
            if (ok) Get.back();
          },
          child: Text('save'.tr),
        ),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('users'.tr)),
      floatingActionButton: FloatingActionButton(onPressed: _create, child: const Icon(Icons.person_add_alt)),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: TextField(
            decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: 'search_users'.tr, isDense: true),
            onChanged: (v) => controller.query.value = v,
          ),
        ),
        SizedBox(
          height: 52,
          child: Obx(() => ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), children: [
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(label: Text('all'.tr), selected: controller.role.value == null, onSelected: (_) => controller.setRole(null)),
                ),
                ...AdminKinds.roles.map((r) => Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(label: Text(r), selected: controller.role.value == r, onSelected: (_) => controller.setRole(r)),
                    )),
              ])),
        ),
        Expanded(
          child: Obx(() {
            if (controller.loading.value && controller.users.isEmpty) return const LoadingView();
            if (controller.error.value != null && controller.users.isEmpty) {
              return ErrorView(message: controller.error.value!, onRetry: controller.load);
            }
            if (controller.users.isEmpty) return EmptyView(message: 'nothing_here'.tr, icon: Icons.people_outline);
            return RefreshIndicator(
              onRefresh: () => ApiCache.forceNetwork(controller.load),
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 96),
                itemCount: controller.users.length,
                itemBuilder: (_, i) {
                  final u = controller.users[i];
                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(child: Text(u.title.isEmpty ? '?' : u.title[0].toUpperCase())),
                      title: Text(u.title),
                      subtitle: Text(u.subtitle),
                      trailing: u.status == null ? null : StatusChip(u.status!),
                      onTap: () => _edit(context, u),
                    ),
                  );
                },
              ),
            );
          }),
        ),
      ]),
    );
  }
}
