import 'package:flutter/material.dart';
import 'package:skardu_travel/core/constants/app_config.dart';

/// "Demo accounts" helper under the login form: tap one to fill the login and password.
/// Only shown when [kShowDemoLogins] is true.
class DemoAccountsCard extends StatelessWidget {
  const DemoAccountsCard({super.key, required this.accounts, required this.onPick});

  final List<DemoAccount> accounts;
  final ValueChanged<DemoAccount> onPick;

  @override
  Widget build(BuildContext context) {
    if (!kShowDemoLogins || accounts.isEmpty) return const SizedBox.shrink();
    final t = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.only(top: 16),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.science_outlined, size: 18),
            const SizedBox(width: 6),
            Text('Demo accounts', style: t.titleSmall),
          ]),
          const SizedBox(height: 4),
          Text('Tap one to fill the form, then log in.', style: t.bodySmall),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final a in accounts)
              ActionChip(
                key: ValueKey('demo_${a.label.toLowerCase()}'),
                avatar: const Icon(Icons.person_outline, size: 18),
                label: Text(a.label),
                tooltip: a.login,
                onPressed: () => onPick(a),
              ),
          ]),
        ]),
      ),
    );
  }
}
