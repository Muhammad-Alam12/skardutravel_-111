import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/widgets/app_network_image.dart';
import 'package:skardu_travel/core/widgets/badge_chips.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../controllers/profile_controller.dart';

class ProfilePage extends GetView<ProfileController> {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text('profile'.tr)),
      body: Obx(() {
        final u = controller.user.value;
        if (u == null) return const LoadingView();
        final avatar = u.avatarUrl;
        return ListView(padding: const EdgeInsets.all(16), children: [
          Row(children: [
            CircleAvatar(
              radius: 34,
              backgroundImage: avatar == null || avatar.isEmpty ? null : appImageProvider(avatar),
              child: avatar == null || avatar.isEmpty ? Text(u.initials, style: t.titleLarge) : null,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(u.fullName, style: t.titleLarge),
                Text(u.email ?? u.phone ?? '', style: t.bodySmall),
                const SizedBox(height: 4),
                Wrap(spacing: 6, children: [
                  Chip(visualDensity: VisualDensity.compact, label: Text(u.role)),
                  if (u.isPartner)
                    Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text(u.isVerified ? 'verified' : u.verification),
                    ),
                ]),
              ]),
            ),
          ]),
          const SizedBox(height: 8),
          BadgeChips(u.badges),
          _tile(Icons.forum_outlined, 'messages'.tr, () => Get.toNamed(Routes.messages)),
          Card(
            child: ListTile(
              leading: const Icon(Icons.stars_outlined, color: Colors.amber),
              title: Text('loyalty_points'.tr),
              trailing: Text('${u.loyaltyPoints}', style: t.titleMedium),
            ),
          ),
          if (u.isPartner)
            Card(
              color: Theme.of(context).colorScheme.primaryContainer,
              child: ListTile(
                leading: const Icon(Icons.storefront_outlined),
                title: Text('partner_area'.tr),
                subtitle: Text(u.isHost ? 'my_hotels'.tr : (u.isDriver ? 'driver_mode'.tr : 'my_tours'.tr)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Get.toNamed(Routes.partner),
              ),
            ),
          if (u.isStaff)
            Card(
              color: Theme.of(context).colorScheme.tertiaryContainer,
              child: ListTile(
                leading: const Icon(Icons.admin_panel_settings_outlined),
                title: Text('admin_panel'.tr),
                subtitle: Text('admin_panel_hint'.tr),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Get.toNamed(Routes.admin),
              ),
            ),
          _tile(Icons.edit_outlined, 'edit_profile'.tr, () => Get.toNamed(Routes.editProfile)),
          _tile(Icons.favorite_outline, 'favorites'.tr, () => Get.toNamed(Routes.favorites)),
          _tile(Icons.add_location_alt_outlined, 'my_places'.tr, () => Get.toNamed(Routes.myPlaces)),
          _tile(Icons.notifications_outlined, 'notifications'.tr, () => Get.toNamed(Routes.notifications)),
          _tile(Icons.download_for_offline_outlined, 'Offline maps', () => Get.toNamed(Routes.offlineRegions)),
          Card(
            child: Obx(() {
              final r = controller.referral.value;
              return ListTile(
                leading: const Icon(Icons.card_giftcard),
                title: Text('referral'.tr),
                subtitle: Text(r == null
                    ? 'Share your code and earn points'
                    : 'Code ${r.code} · ${r.invitedCount} joined · ${r.rewardPoints} pts'),
                trailing: const Icon(Icons.share),
                onTap: r == null ? controller.loadReferral : controller.shareReferral,
              );
            }),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.translate),
              title: Text('language'.tr),
              trailing: Obx(() => SegmentedButton<String>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: 'en', label: Text('English')),
                      ButtonSegment(value: 'ur', label: Text('اردو')),
                    ],
                    selected: {controller.language.value},
                    onSelectionChanged: (s) => controller.setLanguage(s.first),
                  )),
            ),
          ),
          Card(
            child: Obx(() => SwitchListTile(
                  secondary: const Icon(Icons.dark_mode_outlined),
                  title: Text('dark_mode'.tr),
                  value: controller.darkMode.value ?? Get.isPlatformDarkMode,
                  onChanged: controller.setDarkMode,
                )),
          ),
          if (!u.isPartner) _tile(Icons.handshake_outlined, 'become_partner'.tr, () => Get.toNamed(Routes.becomePartner)),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            onPressed: () => Get.dialog(AlertDialog(
              title: Text('logout'.tr),
              content: const Text('Are you sure you want to log out?'),
              actions: [
                TextButton(onPressed: Get.back, child: Text('cancel'.tr)),
                FilledButton(onPressed: () {
                  Get.back();
                  controller.logout();
                }, child: Text('logout'.tr)),
              ],
            )),
            icon: const Icon(Icons.logout),
            label: Text('logout'.tr),
          ),
        ]);
      }),
    );
  }

  Widget _tile(IconData icon, String title, VoidCallback onTap) => Card(
        child: ListTile(leading: Icon(icon), title: Text(title), trailing: const Icon(Icons.chevron_right), onTap: onTap),
      );
}
