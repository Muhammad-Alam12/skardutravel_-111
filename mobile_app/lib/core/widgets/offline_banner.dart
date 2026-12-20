import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../constants/app_strings.dart';
import '../network/network_info.dart';

/// Shows a thin banner while the device is offline.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<NetworkInfoImpl>()) return const SizedBox.shrink();
    final net = Get.find<NetworkInfoImpl>();
    return Obx(() => net.online.value
        ? const SizedBox.shrink()
        : Material(
            color: Colors.orange.shade700,
            child: const SafeArea(
              bottom: false,
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 6, horizontal: 12),
                child: Row(children: [
                  Icon(Icons.cloud_off, color: Colors.white, size: 16),
                  SizedBox(width: 8),
                  Expanded(child: Text(AppStrings.offline, style: TextStyle(color: Colors.white, fontSize: 12))),
                ]),
              ),
            ),
          ));
  }
}
