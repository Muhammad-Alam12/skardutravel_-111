import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Explains the partner programme. Partner roles are chosen at sign-up and reviewed by the team.
class BecomePartnerPage extends StatelessWidget {
  const BecomePartnerPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    Widget item(IconData icon, String title, String body) => Card(
          child: ListTile(leading: Icon(icon, size: 32), title: Text(title, style: t.titleMedium), subtitle: Text(body)),
        );
    return Scaffold(
      appBar: AppBar(title: Text('become_partner'.tr)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text('Earn with Skardu Travel', style: t.headlineSmall),
        const SizedBox(height: 8),
        const Text('List your hotel, drive travelers or guide treks. Travelers pay you directly '
            '(cash, JazzCash, Easypaisa or bank transfer); a small commission is settled monthly.'),
        const SizedBox(height: 12),
        item(Icons.hotel, 'Hotel / guesthouse host', 'Add rooms and prices, block dates, accept bookings and check guests in with a QR scan.'),
        item(Icons.directions_car, 'Driver', 'Go online, get ride requests nearby, send your fare and publish fixed routes like Skardu - Deosai.'),
        item(Icons.hiking, 'Tour guide', 'Publish treks and tours, manage group bookings and chat with travelers.'),
        const SizedBox(height: 12),
        Text('How to join', style: t.titleMedium),
        const SizedBox(height: 6),
        const Text('1. Create a new account and choose Hotel host, Driver or Guide.\n'
            '2. Add your CNIC and payout account in your profile.\n'
            '3. Our team verifies your documents (usually within 48 hours).\n'
            '4. Once approved your listings appear to travelers with a verified badge.'),
        const SizedBox(height: 16),
        const Text('Already have a traveler account? Contact support from the help section and we can switch your role.'),
      ]),
    );
  }
}
