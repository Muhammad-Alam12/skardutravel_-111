import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/app/theme/app_theme.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/skeleton.dart';
import 'package:skardu_travel/core/widgets/snack.dart';

import '../controllers/safety_controllers.dart';

/// Emergency SOS: a big pulsing red button (hold to send your location), emergency numbers,
/// the nearest hospital and a "Share live trip" switch.
class EmergencyPage extends GetView<EmergencyController> {
  const EmergencyPage({super.key});

  void _confirmSos() {
    final msg = TextEditingController();
    Get.dialog(AlertDialog(
      title: Text('send_sos_q'.tr),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('sos_explain'.tr),
        const SizedBox(height: 8),
        TextField(controller: msg, decoration: InputDecoration(labelText: 'what_happened'.tr)),
      ]),
      actions: [
        TextButton(onPressed: Get.back, child: Text('cancel'.tr)),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
          onPressed: () {
            Get.back();
            controller.sendSos(message: msg.text.trim());
          },
          child: Text('send_sos'.tr),
        ),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text('emergency_sos'.tr, style: t.titleLarge?.copyWith(color: scheme.primary, fontWeight: FontWeight.w600)),
      ),
      body: Obx(() {
        final info = controller.info.value;
        final hospital = controller.nearestHospital;
        return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
          Center(
            child: _SosButton(
              sending: controller.sending.value,
              onHold: () {
                HapticFeedback.heavyImpact();
                controller.sendSos();
              },
              onTap: _confirmSos,
            ),
          ),
          const SizedBox(height: 10),
          Text('hold_to_send'.tr, textAlign: TextAlign.center, style: t.bodyLarge?.copyWith(color: scheme.onSurfaceVariant)),
          const SizedBox(height: 20),
          if (controller.loading.value && info == null) const Skeleton(height: 220, radius: AppRadius.lg),
          if (info != null) ...[
            if (info.fromCache)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text('offline_saved_numbers'.tr, style: const TextStyle(color: AppColors.warning)),
              ),
            Container(
              decoration: AppDecor.card(context),
              clipBehavior: Clip.antiAlias,
              child: Column(children: [
                for (var i = 0; i < info.numbers.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  ListTile(
                    title: Text('${info.numbers[i].name} ${info.numbers[i].name.contains(info.numbers[i].phone) ? '' : info.numbers[i].phone}'.trim()),
                    trailing: Icon(Icons.call, color: scheme.primary),
                    onTap: () => controller.call(info.numbers[i].phone),
                  ),
                ],
              ]),
            ),
            const SizedBox(height: 14),
            if (hospital != null)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardTheme.color,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: scheme.outlineVariant),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text.rich(TextSpan(children: [
                    TextSpan(text: '${'nearest_hospital'.tr}: ', style: const TextStyle(fontWeight: FontWeight.w700)),
                    TextSpan(text: [hospital.name, if (hospital.distanceKm != null) Fmt.km(hospital.distanceKm)].join(', ')),
                  ])),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: () => controller.directions(hospital),
                    icon: const Icon(Icons.directions),
                    label: Text('get_directions'.tr),
                  ),
                  if (hospital.phone != null)
                    TextButton.icon(
                      onPressed: () => controller.call(hospital.phone!),
                      icon: const Icon(Icons.call),
                      label: Text(hospital.phone!),
                    ),
                ]),
              ),
            if (info.nearest.length > 1) ...[
              const SizedBox(height: 10),
              for (final p in info.nearest.where((p) => p != hospital))
                Card(
                  child: ListTile(
                    leading: Icon(p.category == 'police' ? Icons.local_police : Icons.local_hospital),
                    title: Text(p.name),
                    subtitle: Text([p.category, if (p.distanceKm != null) Fmt.km(p.distanceKm)].join(' · ')),
                    trailing: p.phone == null ? null : IconButton(icon: const Icon(Icons.call), onPressed: () => controller.call(p.phone!)),
                  ),
                ),
            ],
          ],
          const SizedBox(height: 10),
          const _ShareTripSwitch(),
        ]);
      }),
    );
  }
}

/// The "Share live trip" switch: starts a trip-share link and keeps sending your location while on.
class _ShareTripSwitch extends StatelessWidget {
  const _ShareTripSwitch();

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<TripShareController>(tag: EmergencyController.shareTag)) return const SizedBox.shrink();
    final c = Get.find<TripShareController>(tag: EmergencyController.shareTag);
    return Container(
      decoration: AppDecor.card(context),
      child: Obx(() => SwitchListTile(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
            title: Text('share_live_trip'.tr),
            subtitle: c.sharing.value && c.lastPush.value != null
                ? Text('${'location_sent'.tr} ${Fmt.dateTime(c.lastPush.value!)}')
                : null,
            value: c.sharing.value,
            onChanged: c.busy.value
                ? null
                : (on) async {
                    if (on) {
                      await c.start();
                    } else {
                      c.stop();
                      Snack.info('sharing_stopped'.tr);
                    }
                  },
          )),
    );
  }
}

/// Big red round button with a pulsing halo. Hold to send; a tap asks first.
class _SosButton extends StatefulWidget {
  const _SosButton({required this.sending, required this.onHold, required this.onTap});
  final bool sending;
  final VoidCallback onHold;
  final VoidCallback onTap;

  @override
  State<_SosButton> createState() => _SosButtonState();
}

class _SosButtonState extends State<_SosButton> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const size = 140.0;
    return Semantics(
      button: true,
      label: 'hold_to_send'.tr,
      child: SizedBox(
        width: size + 60,
        height: size + 60,
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (_, child) {
            final v = _pulse.value;
            return Stack(alignment: Alignment.center, children: [
              for (final phase in [0.0, 0.5])
                Builder(builder: (_) {
                  final p = (v + phase) % 1.0;
                  return Container(
                    width: size + 60 * p,
                    height: size + 60 * p,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.danger.withValues(alpha: 0.28 * (1 - p)),
                    ),
                  );
                }),
              child!,
            ]);
          },
          child: GestureDetector(
            key: const Key('sos_button'),
            onLongPress: widget.sending ? null : widget.onHold,
            onTap: widget.sending ? null : widget.onTap,
            child: Container(
              width: size,
              height: size,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.danger,
                boxShadow: [BoxShadow(color: Color(0x55D93B35), blurRadius: 20, offset: Offset(0, 8))],
              ),
              child: widget.sending
                  ? const Center(child: CircularProgressIndicator(color: Colors.white))
                  : const Icon(Icons.phone_in_talk, color: Colors.white, size: 56),
            ),
          ),
        ),
      ),
    );
  }
}
