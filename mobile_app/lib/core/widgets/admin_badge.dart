import 'package:flutter/material.dart';

/// Small "ADMIN" pill shown in the admin app's app bars and login screen.
class AdminBadge extends StatelessWidget {
  const AdminBadge({super.key, this.label = 'ADMIN'});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: scheme.error, borderRadius: BorderRadius.circular(6)),
      child: Text(
        label,
        style: TextStyle(color: scheme.onError, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.2),
      ),
    );
  }
}
