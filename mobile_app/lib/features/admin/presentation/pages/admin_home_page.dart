import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:skardu_travel/app/flavor.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/widgets/admin_badge.dart';
import 'package:skardu_travel/features/auth/presentation/controllers/session_controller.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../controllers/admin_controllers.dart';
import '../widgets/admin_drawer.dart';

/// Admin panel home: key numbers and the way into every admin tool.
class AdminHomePage extends GetView<AdminDashboardController> {
  const AdminHomePage({super.key});

  static const _stats = <(String, String, IconData)>[
    ('bookings_today', 'Bookings today', Icons.today),
    ('bookings_total', 'Bookings total', Icons.receipt_long),
    ('users', 'Users', Icons.people),
    ('active_users_7d', 'Active users (7 days)', Icons.trending_up),
    ('open_disputes', 'Open disputes', Icons.gavel),
    ('open_sos', 'Open SOS', Icons.sos),
  ];

  static const _pending = <(String, String)>[
    ('pending_hotels', 'Hotels'),
    ('pending_vehicles', 'Vehicles'),
    ('pending_tours', 'Tours'),
    ('pending_places', 'Places'),
    ('pending_road_reports', 'Road reports'),
    ('pending_posts', 'Posts'),
    ('pending_partners', 'Partners'),
  ];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    Widget tile(IconData icon, String title, String route, {String? badge}) => Card(
          child: ListTile(
            leading: CircleAvatar(child: Icon(icon)),
            title: Text(title),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              if (badge != null && badge != '0') Badge(label: Text(badge)),
              const Icon(Icons.chevron_right),
            ]),
            onTap: () async {
              await Get.toNamed(route);
              controller.load();
            },
          ),
        );
    final adminApp = AppFlavor.isAdmin;
    return Scaffold(
      // the admin app opens here: drawer with every tool and log out
      drawer: adminApp ? const AdminDrawer() : null,
      appBar: AppBar(
        title: adminApp
            ? Row(children: [Text('admin_panel'.tr), const SizedBox(width: 8), const AdminBadge()])
            : Text('admin_panel'.tr),
        actions: [
          IconButton(onPressed: controller.load, icon: const Icon(Icons.refresh)),
          if (adminApp)
            IconButton(
              tooltip: 'logout'.tr,
              onPressed: () => Get.find<SessionController>().logout(),
              icon: const Icon(Icons.logout),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ApiCache.forceNetwork(controller.load),
        child: Obx(() {
          final d = controller.dashboard.value;
          if (d == null && controller.loading.value) return const LoadingView();
          if (d == null && controller.error.value != null) return ErrorView(message: controller.error.value!, onRetry: controller.load);
          return ListView(padding: const EdgeInsets.all(12), children: [
            if (d != null) ...[
              Card(
                color: Theme.of(context).colorScheme.primaryContainer,
                child: ListTile(
                  leading: const Icon(Icons.payments_outlined),
                  title: Text('commission_revenue'.tr),
                  trailing: Text(Fmt.pkr(d['commission_revenue']), style: t.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                ),
              ),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 1.25,
                children: _stats
                    .map((s) => Card(
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                              Icon(s.$3, size: 20),
                              Text('${d[s.$1]}', style: t.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                              Text(s.$2, textAlign: TextAlign.center, maxLines: 2, style: t.bodySmall),
                            ]),
                          ),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 4),
              Wrap(spacing: 6, runSpacing: 6, children: _pending
                  .map((p) => Chip(
                        avatar: CircleAvatar(
                          backgroundColor: d[p.$1] > 0 ? Colors.orange : Colors.green,
                          child: Text('${d[p.$1]}', style: const TextStyle(fontSize: 11, color: Colors.white)),
                        ),
                        label: Text(p.$2),
                      ))
                  .toList()),
            ],
            const SizedBox(height: 8),
            tile(Icons.fact_check_outlined, 'approvals'.tr, Routes.adminApprovals, badge: d == null ? null : '${d.pendingTotal}'),
            tile(Icons.inventory_2_outlined, 'manage_listings'.tr, Routes.adminManage),
            tile(Icons.people_outline, 'users'.tr, Routes.adminUsers),
            tile(Icons.local_offer_outlined, 'my_offers'.tr, Routes.myOffers),
            tile(Icons.confirmation_number_outlined, 'promo_codes'.tr, Routes.adminPromo),
            tile(Icons.campaign_outlined, 'broadcast'.tr, Routes.adminBroadcast),
            tile(Icons.event_note_outlined, 'events_guides'.tr, Routes.adminContent),
            tile(Icons.insights_outlined, 'analytics'.tr, Routes.adminAnalytics),
            SectionHeader('safety_money'.tr),
            tile(Icons.sos_outlined, 'sos_alerts'.tr, Routes.adminSos, badge: d == null ? null : '${d['open_sos']}'),
            tile(Icons.gavel_outlined, 'disputes'.tr, Routes.adminDisputes, badge: d == null ? null : '${d['open_disputes']}'),
            tile(Icons.account_balance_wallet_outlined, 'payouts'.tr, Routes.adminPayouts),
            tile(Icons.receipt_long_outlined, 'all_bookings'.tr, Routes.adminBookings),
            if (d != null && d.topSearches.isNotEmpty) ...[
              SectionHeader('top_searches'.tr),
              Wrap(spacing: 6, children: d.topSearches.map((e) => Chip(label: Text('${e.key} (${e.value})'))).toList()),
            ],
          ]);
        }),
      ),
    );
  }
}
