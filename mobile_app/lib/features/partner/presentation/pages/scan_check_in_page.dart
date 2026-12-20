import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:skardu_travel/core/utils/formatters.dart';

import '../controllers/check_in_controller.dart';

class ScanCheckInPage extends StatefulWidget {
  const ScanCheckInPage({super.key});

  @override
  State<ScanCheckInPage> createState() => _ScanCheckInPageState();
}

class _ScanCheckInPageState extends State<ScanCheckInPage> {
  final c = Get.find<CheckInController>();
  final _scanner = MobileScannerController(detectionSpeed: DetectionSpeed.noDuplicates);
  final _code = TextEditingController();

  @override
  void dispose() {
    _scanner.dispose();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text('check_in'.tr),
        actions: [
          IconButton(onPressed: () => _scanner.toggleTorch(), icon: const Icon(Icons.flashlight_on_outlined)),
        ],
      ),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 280,
            child: MobileScanner(
              controller: _scanner,
              onDetect: (capture) {
                for (final b in capture.barcodes) {
                  final v = b.rawValue;
                  if (v != null && v.isNotEmpty) {
                    c.onScanned(v);
                    break;
                  }
                }
              },
              errorBuilder: (context, error) => Container(
                color: Colors.black12,
                alignment: Alignment.center,
                padding: const EdgeInsets.all(16),
                child: Text('Camera not available: ${error.errorCode.name}. Type the code below.', textAlign: TextAlign.center),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: TextField(
              controller: _code,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(labelText: 'Booking code', prefixIcon: Icon(Icons.confirmation_number_outlined)),
              onSubmitted: c.checkIn,
            ),
          ),
          const SizedBox(width: 8),
          Obx(() => FilledButton(onPressed: c.busy.value ? null : () => c.checkIn(_code.text), child: const Text('Check in'))),
        ]),
        const SizedBox(height: 12),
        Obx(() {
          final b = c.last.value;
          if (b == null) return const SizedBox.shrink();
          return Card(
            color: Colors.green.shade50,
            child: ListTile(
              leading: const Icon(Icons.check_circle, color: Colors.green, size: 36),
              title: Text('${b.guestName ?? 'Guest'} · ${b.code}'),
              subtitle: Text([
                b.title,
                if (b.checkIn != null) '${Fmt.date(b.checkIn)} → ${Fmt.date(b.checkOut)}',
                '${b.guests} guest(s) · ${Fmt.pkr(b.payable)} · ${b.paymentStatus}',
              ].join('\n')),
              trailing: IconButton(icon: const Icon(Icons.qr_code_scanner), onPressed: c.resetScan, tooltip: 'Scan next'),
            ),
          );
        }),
        Obx(() {
          final code = c.lastOfflineCode.value;
          if (code == null) return const SizedBox.shrink();
          return Card(
            color: Colors.orange.shade50,
            child: ListTile(
              leading: const Icon(Icons.sms_outlined, color: Colors.orange),
              title: Text('No internet. $code saved on this phone.'),
              subtitle: const Text('It is sent automatically when you are online. You can also confirm by SMS now.'),
              trailing: TextButton(onPressed: () => c.smsFallback(code), child: const Text('SMS')),
            ),
          );
        }),
        Obx(() => c.pending.isEmpty
            ? const SizedBox.shrink()
            : Card(
                child: ListTile(
                  leading: const Icon(Icons.cloud_upload_outlined),
                  title: Text('${c.pending.length} check-in(s) waiting to sync', style: t.titleSmall),
                  subtitle: Text(c.pending.join(', ')),
                  trailing: TextButton(onPressed: c.retryPending, child: Text('retry'.tr)),
                ),
              )),
      ]),
    );
  }
}
