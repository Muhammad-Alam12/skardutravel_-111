import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:skardu_travel/app/flavor.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/app/theme/app_theme.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:skardu_travel/core/widgets/app_network_image.dart';
import 'package:skardu_travel/core/widgets/skeleton.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';
import 'package:skardu_travel/features/auth/presentation/controllers/session_controller.dart';

import '../../domain/entities/admin_entities.dart';
import '../controllers/admin_controllers.dart';
import '../widgets/admin_charts.dart';
import '../widgets/admin_drawer.dart';

/// Admin dashboard (dark navy): 4 stat tiles, bookings over the last 14 days, pending approvals with
/// approve / reject, and every admin tool below.
class AdminHomePage extends GetView<AdminDashboardController> {
  const AdminHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final adminApp = AppFlavor.isAdmin;
    return Theme(
      data: AppTheme.adminDashboard(),
      child: Builder(builder: (context) {
        final t = Theme.of(context).textTheme;
        return Scaffold(
          drawer: adminApp ? const AdminDrawer() : null,
          appBar: AppBar(
            centerTitle: true,
            leading: Obx(() {
              final sos = controller.dashboard.value?['open_sos'] ?? 0;
              return IconButton(
                tooltip: 'sos_alerts'.tr,
                onPressed: () => _open(Routes.adminSos),
                icon: Badge(isLabelVisible: sos > 0, smallSize: 8, child: const Icon(Icons.notifications_none)),
              );
            }),
            title: Text('admin_dashboard'.tr, style: t.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w500)),
            actions: [
              if (!adminApp) IconButton(tooltip: 'retry'.tr, onPressed: controller.load, icon: const Icon(Icons.refresh)),
              Builder(
                builder: (ctx) => IconButton(
                  key: const Key('admin_profile'),
                  tooltip: 'menu'.tr,
                  onPressed: adminApp ? () => Scaffold.of(ctx).openDrawer() : null,
                  icon: CircleAvatar(
                    radius: 16,
                    backgroundColor: AppColors.navyLine,
                    child: Text(_initials(), style: const TextStyle(fontSize: 12, color: Colors.white)),
                  ),
                ),
              ),
            ],
          ),
          bottomNavigationBar: adminApp
              ? Builder(
                  builder: (ctx) => NavigationBar(
                    selectedIndex: 0,
                    onDestinationSelected: (i) => switch (i) {
                      1 => _open(Routes.adminBookings),
                      2 => _open(Routes.adminApprovals),
                      3 => _open(Routes.adminAnalytics),
                      4 => Scaffold.of(ctx).openDrawer(),
                      _ => null,
                    },
                    destinations: [
                      NavigationDestination(icon: const Icon(Icons.dashboard_outlined), selectedIcon: const Icon(Icons.dashboard), label: 'dashboard'.tr),
                      NavigationDestination(icon: const Icon(Icons.event_note_outlined), label: 'bookings'.tr),
                      NavigationDestination(icon: const Icon(Icons.fact_check_outlined), label: 'requests'.tr),
                      NavigationDestination(icon: const Icon(Icons.bar_chart), label: 'analytics'.tr),
                      NavigationDestination(icon: const Icon(Icons.person_outline), label: 'profile'.tr),
                    ],
                  ),
                )
              : null,
          body: RefreshIndicator(
            onRefresh: () => ApiCache.forceNetwork(controller.load),
            child: Obx(() {
              final d = controller.dashboard.value;
              if (d == null && controller.loading.value) return const _DashboardSkeleton();
              if (d == null && controller.error.value != null) {
                return ListView(children: [ErrorView(message: controller.error.value!, onRetry: controller.load)]);
              }
              final dash = d ?? const AdminDashboard();
              return ListView(padding: const EdgeInsets.fromLTRB(14, 8, 14, 24), children: [
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 2.05,
                  children: [
                    _StatTile('bookings_today'.tr, '${dash['bookings_today']}', Icons.event_available_outlined),
                    _StatTile('revenue'.tr, 'Rs ${compactPkr(dash['commission_revenue'])}', Icons.payments_outlined),
                    _StatTile('pending_approvals'.tr, '${dash.pendingTotal}', Icons.description_outlined,
                        onTap: () => _open(Routes.adminApprovals)),
                    _StatTile('open_sos'.tr, '${dash['open_sos']}', Icons.sos,
                        iconColor: AppColors.danger, onTap: () => _open(Routes.adminSos)),
                  ],
                ),
                const SizedBox(height: 12),
                _BookingsCard(controller: controller),
                const SizedBox(height: 18),
                Row(children: [
                  Expanded(child: Text('pending_approvals'.tr, style: t.titleMedium?.copyWith(color: Colors.white))),
                  TextButton(onPressed: () => _open(Routes.adminApprovals), child: Text('see_all'.tr)),
                ]),
                if (controller.pendingLoading.value && controller.pending.isEmpty)
                  const Skeleton(height: 64, radius: AppRadius.md)
                else if (controller.pending.isEmpty)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.done_all, color: AppColors.success),
                      title: Text('nothing_pending'.tr),
                    ),
                  )
                else
                  for (final item in controller.pending) _PendingRow(item, controller: controller),
                const SizedBox(height: 18),
                Text('admin_tools'.tr, style: t.titleMedium?.copyWith(color: Colors.white)),
                const SizedBox(height: 6),
                _tile(Icons.forum_outlined, 'messages'.tr, Routes.messages),
                _tile(Icons.inventory_2_outlined, 'manage_listings'.tr, Routes.adminManage),
                _tile(Icons.people_outline, 'users'.tr, Routes.adminUsers),
                _tile(Icons.local_offer_outlined, 'my_offers'.tr, Routes.myOffers),
                _tile(Icons.confirmation_number_outlined, 'promo_codes'.tr, Routes.adminPromo),
                _tile(Icons.campaign_outlined, 'broadcast'.tr, Routes.adminBroadcast),
                _tile(Icons.event_note_outlined, 'events_guides'.tr, Routes.adminContent),
                _tile(Icons.insights_outlined, 'analytics'.tr, Routes.adminAnalytics),
                _tile(Icons.gavel_outlined, 'disputes'.tr, Routes.adminDisputes, badge: '${dash['open_disputes']}'),
                _tile(Icons.account_balance_wallet_outlined, 'payouts'.tr, Routes.adminPayouts),
                _tile(Icons.receipt_long_outlined, 'all_bookings'.tr, Routes.adminBookings),
                if (dash.topSearches.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text('top_searches'.tr, style: t.titleMedium?.copyWith(color: Colors.white)),
                  const SizedBox(height: 6),
                  Wrap(spacing: 6, runSpacing: 6, children: dash.topSearches.map((e) => Chip(label: Text('${e.key} (${e.value})'))).toList()),
                ],
                if (adminApp) ...[
                  const SizedBox(height: 16),
                  TextButton.icon(
                    onPressed: () => Get.find<SessionController>().logout(),
                    icon: const Icon(Icons.logout),
                    label: Text('logout'.tr),
                  ),
                ],
              ]);
            }),
          ),
        );
      }),
    );
  }

  static String _initials() {
    if (!Get.isRegistered<SessionController>()) return 'A';
    final name = Get.find<SessionController>().user.value?.fullName ?? '';
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'A';
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  Future<void> _open(String route) async {
    await Get.toNamed(route);
    controller.load();
  }

  Widget _tile(IconData icon, String title, String route, {String? badge}) => Card(
        child: ListTile(
          leading: Icon(icon, color: AppColors.primaryLight),
          title: Text(title, style: const TextStyle(color: Colors.white)),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            if (badge != null && badge != '0') Badge(label: Text(badge)),
            const Icon(Icons.chevron_right, color: Colors.white54),
          ]),
          onTap: () => _open(route),
        ),
      );
}

class _StatTile extends StatelessWidget {
  const _StatTile(this.label, this.value, this.icon, {this.iconColor, this.onTap});
  final String label;
  final String value;
  final IconData icon;
  final Color? iconColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Material(
      color: AppColors.navyCard,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 10, 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text(label,
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: t.bodySmall?.copyWith(color: Colors.white70)),
              ),
              Icon(icon, size: 20, color: iconColor ?? AppColors.primaryLight),
            ]),
            const Spacer(),
            FittedBox(
              child: Text(value, style: t.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
            ),
          ]),
        ),
      ),
    );
  }
}

/// "Bookings, last 14 days" line chart with a soft gradient under the line.
class _BookingsCard extends StatelessWidget {
  const _BookingsCard({required this.controller});
  final AdminDashboardController controller;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 16, 8),
      decoration: BoxDecoration(color: AppColors.navyCard, borderRadius: BorderRadius.circular(AppRadius.md)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('bookings_14_days'.tr, style: t.titleMedium?.copyWith(color: Colors.white)),
        const SizedBox(height: 12),
        SizedBox(
          height: 150,
          child: Obx(() {
            final days = controller.lastDays(14);
            if (days.isEmpty) {
              return controller.analytics.value == null
                  ? const Skeleton(height: 150, radius: AppRadius.sm)
                  : Center(child: Text('no_bookings_yet'.tr, style: const TextStyle(color: Colors.white70)));
            }
            return BookingsLineChart(days: days);
          }),
        ),
      ]),
    );
  }
}

/// fl_chart line chart of bookings per day (also used by tests).
class BookingsLineChart extends StatelessWidget {
  const BookingsLineChart({super.key, required this.days});
  final List<({String day, int bookings, double gross})> days;

  @override
  Widget build(BuildContext context) {
    final maxY = days.fold<int>(0, (m, d) => math.max(m, d.bookings)).toDouble();
    final interval = niceInterval(maxY, ticks: 3);
    final spots = [for (var i = 0; i < days.length; i++) FlSpot(i.toDouble(), days[i].bookings.toDouble())];
    String label(int i) {
      final d = DateTime.tryParse(days[i].day);
      return d == null ? '' : DateFormat('d MMM').format(d);
    }

    const axis = TextStyle(color: Colors.white60, fontSize: 10);
    return LineChart(LineChartData(
      minY: 0,
      maxY: math.max(maxY, 1) + interval * 0.3,
      gridData: FlGridData(
        drawVerticalLine: false,
        horizontalInterval: interval,
        getDrawingHorizontalLine: (_) => const FlLine(color: AppColors.navyLine, strokeWidth: 1),
      ),
      borderData: FlBorderData(show: false),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(),
        rightTitles: const AxisTitles(),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 28,
            interval: interval,
            getTitlesWidget: (v, _) => Text(v.round().toString(), style: axis),
          ),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 22,
            interval: 1,
            getTitlesWidget: (v, meta) {
              final i = v.round();
              if (i < 0 || i >= days.length || v != i.toDouble()) return const SizedBox.shrink();
              final step = math.max(1, (days.length / 5).ceil());
              if (i % step != 0 && i != days.length - 1) return const SizedBox.shrink();
              return Padding(padding: const EdgeInsets.only(top: 4), child: Text(label(i), style: axis));
            },
          ),
        ),
      ),
      lineTouchData: LineTouchData(
        touchTooltipData: LineTouchTooltipData(
          getTooltipItems: (spots) => spots
              .map((s) => LineTooltipItem('${label(s.x.round())}\n${s.y.round()}',
                  const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)))
              .toList(),
        ),
      ),
      lineBarsData: [
        LineChartBarData(
          spots: spots,
          isCurved: true,
          preventCurveOverShooting: true,
          color: AppColors.primaryLight,
          barWidth: 2.5,
          dotData: FlDotData(
            checkToShowDot: (s, _) => s.x == spots.last.x,
            getDotPainter: (_, __, ___, ____) =>
                FlDotCirclePainter(radius: 4, color: Colors.white, strokeColor: AppColors.primaryLight, strokeWidth: 2.5),
          ),
          belowBarData: BarAreaData(
            show: true,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.primaryLight.withValues(alpha: 0.55), AppColors.primary.withValues(alpha: 0.05)],
            ),
          ),
        ),
      ],
    ));
  }
}

class _PendingRow extends StatelessWidget {
  const _PendingRow(this.item, {required this.controller});
  final AdminItem item;
  final AdminDashboardController controller;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    Widget action(bool approve) => Column(mainAxisSize: MainAxisSize.min, children: [
          IconButton.filled(
            key: Key('${approve ? 'approve' : 'reject'}_${item.kind}_${item.id}'),
            style: IconButton.styleFrom(
              backgroundColor: (approve ? AppColors.success : AppColors.danger).withValues(alpha: 0.28),
              foregroundColor: approve ? const Color(0xFF7EE2A8) : const Color(0xFFFF9A94),
              minimumSize: const Size(36, 36),
              fixedSize: const Size(36, 36),
              padding: EdgeInsets.zero,
            ),
            onPressed: () => controller.decide(item, approve: approve),
            icon: Icon(approve ? Icons.check : Icons.close, size: 20),
          ),
          Text(approve ? 'approve'.tr : 'reject'.tr, style: const TextStyle(fontSize: 10, color: Colors.white70)),
        ]);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: AppColors.navyCard, borderRadius: BorderRadius.circular(AppRadius.md)),
      child: Row(children: [
        AppNetworkImage(item.image, width: 48, height: 48, radius: 10),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(item.title,
                maxLines: 1, overflow: TextOverflow.ellipsis, style: t.titleSmall?.copyWith(color: Colors.white)),
            Text(
              [('kind_${item.kind}').tr, if (item.subtitle.isNotEmpty) item.subtitle].join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.bodySmall?.copyWith(color: Colors.white70),
            ),
          ]),
        ),
        action(true),
        const SizedBox(width: 6),
        action(false),
      ]),
    );
  }
}

class _DashboardSkeleton extends StatelessWidget {
  const _DashboardSkeleton();

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(14), children: const [
        Row(children: [
          Expanded(child: Skeleton(height: 72, radius: AppRadius.md)),
          SizedBox(width: 10),
          Expanded(child: Skeleton(height: 72, radius: AppRadius.md)),
        ]),
        SizedBox(height: 10),
        Row(children: [
          Expanded(child: Skeleton(height: 72, radius: AppRadius.md)),
          SizedBox(width: 10),
          Expanded(child: Skeleton(height: 72, radius: AppRadius.md)),
        ]),
        SizedBox(height: 12),
        Skeleton(height: 190, radius: AppRadius.md),
        SizedBox(height: 12),
        Skeleton(height: 64, radius: AppRadius.md),
      ]);
}
