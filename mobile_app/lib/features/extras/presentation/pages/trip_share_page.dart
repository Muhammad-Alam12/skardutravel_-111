import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/snack.dart';

import '../controllers/safety_controllers.dart';

class TripSharePage extends GetView<TripShareController> {
  const TripSharePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('share_trip'.tr)),
      body: Obx(() => ListView(padding: const EdgeInsets.all(16), children: [
            const Icon(Icons.share_location, size: 64),
            const SizedBox(height: 8),
            const Text(
              'Family and friends can follow your location on a web page, no app needed. '
              'Sharing stops when the link expires or when you stop it.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            if (!controller.sharing.value) ...[
              const Text('Share for'),
              Wrap(spacing: 8, children: [
                for (final h in [2, 6, 12, 24, 48])
                  ChoiceChip(label: Text('$h h'), selected: controller.hours.value == h, onSelected: (_) => controller.hours.value = h),
              ]),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: controller.busy.value ? null : controller.start,
                icon: const Icon(Icons.play_arrow),
                label: const Text('Start sharing'),
              ),
            ] else ...[
              Card(
                child: ListTile(
                  title: SelectableText(controller.url),
                  subtitle: Text(controller.lastPush.value == null
                      ? 'Waiting for GPS...'
                      : 'Last location sent ${Fmt.dateTime(controller.lastPush.value)}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.copy),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: controller.url));
                      Snack.ok('Link copied');
                    },
                  ),
                ),
              ),
              FilledButton.icon(onPressed: controller.share, icon: const Icon(Icons.share), label: const Text('Send link')),
              const SizedBox(height: 8),
              OutlinedButton.icon(onPressed: controller.stop, icon: const Icon(Icons.stop), label: const Text('Stop sharing')),
              const SizedBox(height: 8),
              const Text('Keep this screen open for the most accurate tracking.', textAlign: TextAlign.center),
            ],
          ])),
    );
  }
}
