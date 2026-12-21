import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../../domain/entities/admin_entities.dart';
import '../controllers/admin_controllers.dart';
import '../widgets/admin_charts.dart';

/// Promo codes: list and create.
class AdminPromoPage extends StatefulWidget {
  const AdminPromoPage({super.key});

  @override
  State<AdminPromoPage> createState() => _AdminPromoPageState();
}

class _AdminPromoPageState extends State<AdminPromoPage> {
  final c = Get.find<AdminToolsController>();

  @override
  void initState() {
    super.initState();
    c.loadPromos();
  }

  void _create() {
    final code = TextEditingController();
    final percent = TextEditingController(text: '10');
    final max = TextEditingController();
    final until = Rxn<DateTime>();
    Get.dialog(AlertDialog(
      title: Text('new_promo'.tr),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: code, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(labelText: 'Code (e.g. WINTER25)')),
          TextField(controller: percent, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'discount_percent'.tr)),
          TextField(controller: max, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Max discount (Rs, optional)')),
          Obx(() => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(until.value == null ? 'No end date' : 'Valid until ${Fmt.date(until.value)}'),
                trailing: const Icon(Icons.edit_calendar),
                onTap: () async {
                  final now = DateTime.now();
                  final d = await showDatePicker(context: context, firstDate: now, lastDate: now.add(const Duration(days: 730)), initialDate: now.add(const Duration(days: 30)));
                  if (d != null) until.value = d;
                },
              )),
        ]),
      ),
      actions: [
        TextButton(onPressed: Get.back, child: Text('cancel'.tr)),
        FilledButton(
          onPressed: () async {
            final p = double.tryParse(percent.text.trim());
            if (code.text.trim().isEmpty || p == null || p <= 0 || p > 100) return;
            final ok = await c.createPromo({
              'code': code.text.trim().toUpperCase(),
              'percent_off': p,
              'max_discount': double.tryParse(max.text.trim()),
              'valid_until': until.value == null ? null : Fmt.apiDate(until.value!),
              'is_active': true,
            });
            if (ok) Get.back();
          },
          child: Text('save'.tr),
        ),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('promo_codes'.tr)),
        floatingActionButton: FloatingActionButton(onPressed: _create, child: const Icon(Icons.add)),
        body: Obx(() {
          if (c.loading.value && c.promos.isEmpty) return const LoadingView();
          if (c.promos.isEmpty) return EmptyView(message: c.error.value ?? 'nothing_here'.tr, icon: Icons.confirmation_number_outlined);
          return ListView(
            padding: const EdgeInsets.all(12),
            children: c.promos
                .map((p) => Card(
                      child: ListTile(
                        leading: const Icon(Icons.confirmation_number_outlined),
                        title: Text(p.code, style: const TextStyle(fontWeight: FontWeight.w800)),
                        subtitle: Text([
                          '${p.percentOff.toStringAsFixed(0)}% off',
                          if (p.maxDiscount != null) 'max ${Fmt.pkr(p.maxDiscount!)}',
                          if (p.validUntil != null) 'until ${Fmt.date(p.validUntil)}',
                        ].join(' · ')),
                        trailing: StatusChip(p.isActive ? 'active' : 'off'),
                      ),
                    ))
                .toList(),
          );
        }),
      );
}

/// Broadcast a notification to everyone or to one role.
class AdminBroadcastPage extends StatefulWidget {
  const AdminBroadcastPage({super.key});

  @override
  State<AdminBroadcastPage> createState() => _AdminBroadcastPageState();
}

class _AdminBroadcastPageState extends State<AdminBroadcastPage> {
  final c = Get.find<AdminToolsController>();
  final _title = TextEditingController();
  final _body = TextEditingController();
  String? _role;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('broadcast'.tr)),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          TextField(controller: _title, decoration: InputDecoration(labelText: 'title'.tr, hintText: 'Babusar Pass closed today')),
          const SizedBox(height: 12),
          TextField(controller: _body, maxLines: 4, decoration: InputDecoration(labelText: 'message'.tr)),
          const SizedBox(height: 12),
          DropdownButtonFormField<String?>(
            initialValue: _role,
            decoration: InputDecoration(labelText: 'send_to'.tr),
            items: [
              DropdownMenuItem<String?>(value: null, child: Text('everyone'.tr)),
              ...AdminKinds.roles.map((r) => DropdownMenuItem<String?>(value: r, child: Text(r))),
            ],
            onChanged: (v) => setState(() => _role = v),
          ),
          const SizedBox(height: 20),
          Obx(() => FilledButton.icon(
                onPressed: c.sending.value
                    ? null
                    : () async {
                        final n = await c.broadcast(_title.text, _body.text, role: _role);
                        if (n != null) {
                          _title.clear();
                          _body.clear();
                        }
                      },
                icon: const Icon(Icons.send),
                label: Text('send'.tr),
              )),
        ]),
      );
}

/// Create events (festivals) and info guides.
class AdminContentPage extends StatefulWidget {
  const AdminContentPage({super.key});

  @override
  State<AdminContentPage> createState() => _AdminContentPageState();
}

class _AdminContentPageState extends State<AdminContentPage> {
  final c = Get.find<AdminToolsController>();
  final _evTitle = TextEditingController();
  final _evDesc = TextEditingController();
  final _evPlace = TextEditingController();
  DateTimeRange? _evDates;
  final _gSlug = TextEditingController();
  final _gTitle = TextEditingController();
  final _gBody = TextEditingController();
  String _gCategory = 'safety';

  @override
  void dispose() {
    for (final t in [_evTitle, _evDesc, _evPlace, _gSlug, _gTitle, _gBody]) {
      t.dispose();
    }
    super.dispose();
  }

  Future<void> _saveEvent() async {
    final d = _evDates;
    if (_evTitle.text.trim().isEmpty || d == null) {
      Get.snackbar('events'.tr, 'Title and dates are required');
      return;
    }
    final ok = await c.createEvent({
      'title': _evTitle.text.trim(),
      'description': _evDesc.text.trim(),
      'start_date': Fmt.apiDate(d.start),
      'end_date': Fmt.apiDate(d.end),
      'place_name': _evPlace.text.trim(),
      'photos': <String>[],
    });
    if (ok) {
      setState(() => _evDates = null);
      for (final t in [_evTitle, _evDesc, _evPlace]) {
        t.clear();
      }
    }
  }

  Future<void> _saveGuide() async {
    final slug = _gSlug.text.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
    if (slug.isEmpty || _gTitle.text.trim().isEmpty || _gBody.text.trim().isEmpty) {
      Get.snackbar('guides'.tr, 'Slug, title and text are required');
      return;
    }
    final ok = await c.createGuide({'slug': slug, 'title': _gTitle.text.trim(), 'category': _gCategory, 'body_markdown': _gBody.text.trim()});
    if (ok) {
      for (final t in [_gSlug, _gTitle, _gBody]) {
        t.clear();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text('events_guides'.tr)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text('new_event'.tr, style: t.titleMedium),
        TextField(controller: _evTitle, decoration: InputDecoration(labelText: 'title'.tr, hintText: 'Shandur Polo Festival')),
        TextField(controller: _evDesc, maxLines: 2, decoration: InputDecoration(labelText: 'description'.tr)),
        TextField(controller: _evPlace, decoration: InputDecoration(labelText: 'place'.tr)),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(_evDates == null ? 'pick_dates'.tr : '${Fmt.date(_evDates!.start)} → ${Fmt.date(_evDates!.end)}'),
          trailing: const Icon(Icons.edit_calendar),
          onTap: () async {
            final now = DateTime.now();
            final r = await showDateRangePicker(context: context, firstDate: DateTime(now.year - 1), lastDate: now.add(const Duration(days: 730)));
            if (r != null) setState(() => _evDates = r);
          },
        ),
        FilledButton(onPressed: _saveEvent, child: Text('save'.tr)),
        const Divider(height: 40),
        Text('new_guide'.tr, style: t.titleMedium),
        TextField(controller: _gSlug, decoration: const InputDecoration(labelText: 'Slug (e.g. foreigner-noc)')),
        TextField(controller: _gTitle, decoration: InputDecoration(labelText: 'title'.tr)),
        DropdownButtonFormField<String>(
          initialValue: _gCategory,
          decoration: InputDecoration(labelText: 'category'.tr),
          items: const ['foreigners', 'altitude', 'safety', 'culture'].map((k) => DropdownMenuItem(value: k, child: Text(k))).toList(),
          onChanged: (v) => setState(() => _gCategory = v ?? 'safety'),
        ),
        TextField(controller: _gBody, maxLines: 8, decoration: const InputDecoration(labelText: 'Text (markdown: # heading, - bullet, **bold**)')),
        const SizedBox(height: 8),
        FilledButton(onPressed: _saveGuide, child: Text('save'.tr)),
      ]),
    );
  }
}

/// Bookings by month and type, top cities.
class AdminAnalyticsPage extends StatefulWidget {
  const AdminAnalyticsPage({super.key});

  @override
  State<AdminAnalyticsPage> createState() => _AdminAnalyticsPageState();
}

class _AdminAnalyticsPageState extends State<AdminAnalyticsPage> {
  final c = Get.find<AdminDashboardController>();

  @override
  void initState() {
    super.initState();
    c.loadAnalytics();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('analytics'.tr)),
        body: RefreshIndicator(
          onRefresh: () => ApiCache.forceNetwork(c.loadAnalytics),
          child: Obx(() {
            final a = c.analytics.value;
            if (a == null) {
              return c.error.value != null ? ErrorView(message: c.error.value!, onRetry: c.loadAnalytics) : const LoadingView();
            }
            if (a.totalBookings == 0) {
              return ListView(children: [
                const SizedBox(height: 80),
                EmptyView(icon: Icons.insights_outlined, message: 'no_bookings'.tr, actionLabel: 'refresh'.tr, onAction: c.loadAnalytics),
              ]);
            }
            return ListView(padding: const EdgeInsets.fromLTRB(12, 8, 12, 24), children: [
              Row(children: [
                Expanded(child: _Kpi(label: 'all_bookings'.tr, value: '${a.totalBookings}', icon: Icons.receipt_long)),
                const SizedBox(width: 8),
                Expanded(child: _Kpi(label: 'revenue'.tr, value: Fmt.pkr(a.totalGross), icon: Icons.payments_outlined)),
              ]),
              const SizedBox(height: 8),
              if (a.byDay.isNotEmpty) DailyBookingsChart(title: 'by_day'.tr, days: a.byDay),
              const SizedBox(height: 8),
              if (a.byMonth.isNotEmpty) MonthlyRevenueChart(title: 'revenue_by_month'.tr, months: a.byMonth),
              const SizedBox(height: 8),
              if (a.byType.isNotEmpty) BookingsByTypeChart(title: 'by_type'.tr, byType: a.byType),
              if (a.topCities.isNotEmpty) ...[
                SectionHeader('top_cities'.tr),
                Card(
                  child: Column(children: [
                    for (final e in a.topCities)
                      ListTile(dense: true, leading: const Icon(Icons.location_city), title: Text(e.key), trailing: Text('${e.value}')),
                  ]),
                ),
              ],
            ]);
          }),
        ),
      );
}

class _Kpi extends StatelessWidget {
  const _Kpi({required this.label, required this.value, required this.icon});
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: t.titleLarge?.copyWith(fontWeight: FontWeight.w800))),
              Text(label, style: t.bodySmall),
            ]),
          ),
        ]),
      ),
    );
  }
}
