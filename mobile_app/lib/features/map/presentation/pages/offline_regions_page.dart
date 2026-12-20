import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../controllers/offline_regions_controller.dart';

class OfflineRegionsPage extends GetView<OfflineRegionsController> {
  const OfflineRegionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Offline maps & data')),
      body: Obx(() {
        if (controller.loading.value && controller.regions.isEmpty) return const LoadingView();
        return ListView(padding: const EdgeInsets.all(12), children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.sync),
              title: const Text('Offline data'),
              subtitle: Text('Last synced: ${controller.lastSync.value == null ? 'never' : Fmt.dateTime(DateTime.tryParse(controller.lastSync.value!))}\n'
                  'Map cache: ${controller.cacheMb.value.toStringAsFixed(1)} MB'),
              isThreeLine: true,
              trailing: FilledButton.tonal(onPressed: controller.syncAll, child: const Text('Sync now')),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(children: [
              const Text('Detail level'),
              Expanded(
                child: Slider(
                  value: controller.maxZoom.value.toDouble(),
                  min: 10,
                  max: 15,
                  divisions: 5,
                  label: 'zoom ${controller.maxZoom.value}',
                  onChanged: (v) => controller.maxZoom.value = v.round(),
                ),
              ),
            ]),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              'Download regions on Wi-Fi before you travel. Higher detail uses more storage and data. '
              'Map tiles © OpenStreetMap contributors.',
              style: TextStyle(fontSize: 12),
            ),
          ),
          if (controller.error.value != null && controller.regions.isEmpty)
            ErrorView(message: controller.error.value!, onRetry: controller.load),
          ...controller.regions.map((r) {
            final p = controller.progress[r.id];
            final done = controller.downloaded.contains(r.id);
            return Card(
              child: ListTile(
                leading: Icon(done ? Icons.offline_pin : Icons.map_outlined, color: done ? Colors.green : null),
                title: Text(r.name),
                subtitle: p != null
                    ? LinearProgressIndicator(value: p)
                    : Text('~${controller.estimateTiles(r)} tiles${r.packSizeMb != null ? ' · data pack ${r.packSizeMb!.toStringAsFixed(1)} MB' : ''}'),
                trailing: p != null
                    ? Text('${(p * 100).round()}%')
                    : IconButton(
                        icon: Icon(done ? Icons.refresh : Icons.download),
                        onPressed: () => controller.download(r),
                      ),
              ),
            );
          }),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: controller.clearTiles,
            icon: const Icon(Icons.delete_outline),
            label: const Text('Delete downloaded map tiles'),
          ),
        ]);
      }),
    );
  }
}
