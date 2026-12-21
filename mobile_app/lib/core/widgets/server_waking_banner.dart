import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../network/api_client.dart';

/// Thin banner shown while a request waits on the sleeping free server.
class ServerWakingBanner extends StatelessWidget {
  const ServerWakingBanner({super.key, this.inline = false});

  /// Inline: plain text for the splash screen instead of a coloured bar.
  final bool inline;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: ServerWaking.active,
        builder: (context, waking, _) {
          if (!waking) return const SizedBox.shrink();
          if (inline) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Text('server_waking'.tr, textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).colorScheme.onPrimary)),
            );
          }
          return Material(
            color: Colors.blueGrey.shade700,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
                child: Row(children: [
                  const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                  const SizedBox(width: 8),
                  Expanded(child: Text('server_waking'.tr, style: const TextStyle(color: Colors.white, fontSize: 12))),
                ]),
              ),
            ),
          );
        },
      );
}
