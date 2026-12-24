import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/app/flavor.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/widgets/admin_badge.dart';
import 'package:skardu_travel/features/auth/presentation/controllers/session_controller.dart';

import '../controllers/admin_controllers.dart';

/// Navigation for the admin app: every admin tool one tap away from the dashboard.
class AdminDrawer extends StatelessWidget {
  const AdminDrawer({super.key});

  /// Entries of the "Manage" section: label key, managed kind, icon.
  static const manage = <(String, String, IconData)>[
    ('kind_hotels', 'hotels', Icons.hotel_outlined),
    ('kind_rooms', 'rooms', Icons.bed_outlined),
    ('kind_vehicles', 'vehicles', Icons.directions_car_outlined),
    ('kind_routes', 'routes', Icons.alt_route),
    ('kind_tours', 'tours', Icons.hiking),
    ('kind_places', 'places', Icons.place_outlined),
    ('kind_offers', 'offers', Icons.local_offer_outlined),
  ];

  /// Entries of the "Safety & money" section: label key, route, icon.
  static const safetyMoney = <(String, String, IconData)>[
    ('sos_alerts', Routes.adminSos, Icons.sos_outlined),
    ('disputes', Routes.adminDisputes, Icons.gavel_outlined),
    ('payouts', Routes.adminPayouts, Icons.account_balance_wallet_outlined),
    ('all_bookings', Routes.adminBookings, Icons.receipt_long_outlined),
  ];

  /// Opens [route] on top of the dashboard (so the stack never grows past one page).
  static Future<void> open(String route, {Object? arguments}) async {
    Get.back(); // close the drawer
    if (route == Routes.admin) {
      Get.until((r) => r.settings.name == Routes.admin || r.isFirst);
      return;
    }
    if (route == Routes.adminManage && Get.currentRoute == Routes.adminManage && arguments is String) {
      if (Get.isRegistered<AdminManageController>()) Get.find<AdminManageController>().setKind(arguments);
      return;
    }
    Get.until((r) => r.settings.name == Routes.admin || r.isFirst);
    await Get.toNamed(route, arguments: arguments);
    if (Get.isRegistered<AdminDashboardController>()) Get.find<AdminDashboardController>().load();
  }

  @override
  Widget build(BuildContext context) {
    final session = Get.find<SessionController>();
    final scheme = Theme.of(context).colorScheme;
    Widget item(IconData icon, String title, String route, {Object? arguments}) => ListTile(
          leading: Icon(icon),
          title: Text(title),
          dense: true,
          onTap: () => open(route, arguments: arguments),
        );
    return Drawer(
      child: SafeArea(
        child: ListView(padding: EdgeInsets.zero, children: [
          Container(
            color: scheme.primaryContainer,
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
            child: Obx(() {
              final u = session.user.value;
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(Icons.admin_panel_settings_rounded, color: scheme.onPrimaryContainer),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(AppFlavor.appName,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(color: scheme.onPrimaryContainer)),
                  ),
                  const AdminBadge(),
                ]),
                const SizedBox(height: 8),
                Text(u?.fullName ?? '', style: TextStyle(color: scheme.onPrimaryContainer, fontWeight: FontWeight.w600)),
                Text('${u?.email ?? u?.phone ?? ''} · ${u?.role ?? ''}', style: TextStyle(color: scheme.onPrimaryContainer)),
              ]);
            }),
          ),
          item(Icons.dashboard_outlined, 'Dashboard', Routes.admin),
          item(Icons.fact_check_outlined, 'approvals'.tr, Routes.adminApprovals),
          item(Icons.forum_outlined, 'messages'.tr, Routes.messages),
          const Divider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: Text('manage_listings'.tr, style: Theme.of(context).textTheme.labelLarge),
          ),
          for (final m in manage) item(m.$3, m.$1.tr, Routes.adminManage, arguments: m.$2),
          item(Icons.people_outline, 'users'.tr, Routes.adminUsers),
          const Divider(),
          item(Icons.confirmation_number_outlined, 'promo_codes'.tr, Routes.adminPromo),
          item(Icons.campaign_outlined, 'broadcast'.tr, Routes.adminBroadcast),
          item(Icons.insights_outlined, 'analytics'.tr, Routes.adminAnalytics),
          item(Icons.event_note_outlined, 'events_guides'.tr, Routes.adminContent),
          const Divider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: Text('safety_money'.tr, style: Theme.of(context).textTheme.labelLarge),
          ),
          for (final m in safetyMoney) item(m.$3, m.$1.tr, m.$2),
          const Divider(),
          ListTile(
            leading: Icon(Icons.logout, color: scheme.error),
            title: Text('logout'.tr, style: TextStyle(color: scheme.error)),
            onTap: () {
              Get.back();
              session.logout();
            },
          ),
        ]),
      ),
    );
  }
}
