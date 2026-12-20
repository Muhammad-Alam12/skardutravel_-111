import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../controllers/safety_controllers.dart';

class EmergencyPage extends GetView<EmergencyController> {
  const EmergencyPage({super.key});

  void _confirmSos() {
    final msg = TextEditingController();
    Get.dialog(AlertDialog(
      title: const Text('Send SOS?'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('Your current location is sent to the Skardu Travel support team.'),
        const SizedBox(height: 8),
        TextField(controller: msg, decoration: const InputDecoration(labelText: 'What happened? (optional)')),
      ]),
      actions: [
        TextButton(onPressed: Get.back, child: Text('cancel'.tr)),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Colors.red),
          onPressed: () {
            Get.back();
            controller.sendSos(message: msg.text.trim());
          },
          child: const Text('SEND SOS'),
        ),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('emergency'.tr)),
      body: Obx(() {
        final info = controller.info.value;
        return ListView(padding: const EdgeInsets.all(16), children: [
          SizedBox(
            height: 120,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              ),
              onPressed: controller.sending.value ? null : _confirmSos,
              child: controller.sending.value
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Column(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.sos, size: 44),
                      Text('Hold on - tap to send SOS', style: TextStyle(fontSize: 16)),
                    ]),
            ),
          ),
          const SizedBox(height: 16),
          if (controller.loading.value && info == null) const LoadingView(),
          if (info != null) ...[
            if (info.fromCache)
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text('Offline: showing saved numbers.', style: TextStyle(color: Colors.orange)),
              ),
            const SectionHeader('Emergency numbers'),
            ...info.numbers.map((n) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.call, color: Colors.red),
                    title: Text(n.name),
                    subtitle: Text(n.phone),
                    onTap: () => controller.call(n.phone),
                  ),
                )),
            if (info.nearest.isNotEmpty) ...[
              const SectionHeader('Nearest help'),
              ...info.nearest.map((p) => Card(
                    child: ListTile(
                      leading: Icon(p.category == 'police' ? Icons.local_police : Icons.local_hospital),
                      title: Text(p.name),
                      subtitle: Text([p.category, if (p.distanceKm != null) Fmt.km(p.distanceKm)].join(' · ')),
                      trailing: p.phone == null ? null : IconButton(icon: const Icon(Icons.call), onPressed: () => controller.call(p.phone!)),
                    ),
                  )),
            ],
          ],
        ]);
      }),
    );
  }
}
