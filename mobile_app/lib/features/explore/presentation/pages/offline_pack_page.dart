import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/storage/local_storage.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/utils/result.dart';
import 'package:skardu_travel/features/auth/presentation/controllers/session_controller.dart';
import 'package:skardu_travel/features/bookings/domain/repositories/bookings_repository.dart';
import 'package:skardu_travel/features/extras/domain/repositories/extras_repository.dart';
import 'package:skardu_travel/features/map/domain/repositories/map_repository.dart';
import 'package:skardu_travel/features/planner/domain/repositories/planner_repository.dart';

import '../../domain/repositories/explore_repository.dart';

class PackStep {
  final String key;
  final IconData icon;
  final bool needsLogin;
  final Future<Result<Object?>> Function() run;
  const PackStep(this.key, this.icon, this.run, {this.needsLogin = false});
}

/// One tap saves everything a traveller needs with no signal: places, hotels and roads for search, emergency
/// numbers, guides, phrasebook, trips, bookings with QR codes, exchange rates and flight conditions.
class OfflinePackController extends GetxController {
  final status = <String, String>{}.obs; // key -> waiting | running | done | failed | skipped
  final running = false.obs;
  final lastDone = Rxn<DateTime>();

  static const _kLast = 'offline_pack_saved_at';

  late final List<PackStep> steps = [
    PackStep('pack_places', Icons.map_outlined, () => Get.find<MapRepository>().sync(full: true)),
    PackStep('pack_emergency', Icons.sos, () => Get.find<ExtrasRepository>().emergency(null, null)),
    PackStep('pack_guides', Icons.menu_book_outlined, () => Get.find<ExtrasRepository>().guides()),
    PackStep('pack_phrasebook', Icons.translate, () => Get.find<ExtrasRepository>().phrasebook()),
    PackStep('pack_destinations', Icons.landscape_outlined, () => Get.find<ExploreRepository>().destinations()),
    PackStep('pack_rates', Icons.currency_exchange, () => Get.find<ExploreRepository>().rates('USD')),
    PackStep('pack_flights', Icons.flight, () => Get.find<ExploreRepository>().flights()),
    PackStep('pack_trips', Icons.edit_calendar_outlined, () => Get.find<PlannerRepository>().trips(), needsLogin: true),
    PackStep('pack_bookings', Icons.qr_code_2, () => Get.find<BookingsRepository>().mine(), needsLogin: true),
  ];

  @override
  void onInit() {
    super.onInit();
    final s = Get.find<LocalStorage>().read(_kLast);
    if (s is String) lastDone.value = DateTime.tryParse(s);
    for (final st in steps) {
      status[st.key] = 'waiting';
    }
  }

  bool get _loggedIn => Get.isRegistered<SessionController>() && Get.find<SessionController>().isLoggedIn;

  Future<void> saveAll() async {
    running.value = true;
    for (final st in steps) {
      if (st.needsLogin && !_loggedIn) {
        status[st.key] = 'skipped';
        continue;
      }
      status[st.key] = 'running';
      final r = await st.run();
      status[st.key] = r.isOk ? 'done' : 'failed';
    }
    final now = DateTime.now();
    lastDone.value = now;
    await Get.find<LocalStorage>().write(_kLast, now.toIso8601String());
    running.value = false;
  }
}

class OfflinePackPage extends GetView<OfflinePackController> {
  const OfflinePackPage({super.key});

  Widget _trailing(String s, ColorScheme scheme) => switch (s) {
        'running' => const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
        'done' => const Icon(Icons.check_circle, color: Color(0xFF2E7D32)),
        'failed' => Icon(Icons.error_outline, color: scheme.error),
        'skipped' => Icon(Icons.lock_outline, color: scheme.outline),
        _ => Icon(Icons.radio_button_unchecked, color: scheme.outline),
      };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text('offline_pack'.tr)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Card(
          color: scheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Icon(Icons.signal_wifi_off, size: 36, color: scheme.onPrimaryContainer),
              const SizedBox(width: 12),
              Expanded(child: Text('offline_pack_intro'.tr, style: t.bodyMedium?.copyWith(color: scheme.onPrimaryContainer))),
            ]),
          ),
        ),
        const SizedBox(height: 8),
        Obx(() => Column(children: [
              for (final st in controller.steps)
                ListTile(
                  leading: Icon(st.icon, color: scheme.primary),
                  title: Text(st.key.tr),
                  subtitle: controller.status[st.key] == 'skipped' ? Text('log_in_first'.tr) : null,
                  trailing: _trailing(controller.status[st.key] ?? 'waiting', scheme),
                ),
            ])),
        const SizedBox(height: 12),
        Obx(() => FilledButton.icon(
              onPressed: controller.running.value ? null : controller.saveAll,
              icon: const Icon(Icons.download_for_offline_outlined),
              label: Text('save_for_offline'.tr),
            )),
        const SizedBox(height: 8),
        Obx(() {
          final d = controller.lastDone.value;
          return Text(d == null ? 'offline_maps_tip'.tr : '${'last_saved'.tr}: ${Fmt.dateTime(d)}. ${'offline_maps_tip'.tr}',
              style: t.bodySmall?.copyWith(color: scheme.outline));
        }),
      ]),
    );
  }
}
