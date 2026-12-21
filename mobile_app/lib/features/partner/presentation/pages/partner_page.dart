import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/features/auth/presentation/controllers/session_controller.dart';

/// Partner dashboard: tools depend on the user's role (host / driver / guide).
class PartnerPage extends StatelessWidget {
  const PartnerPage({super.key});

  @override
  Widget build(BuildContext context) {
    final u = Get.find<SessionController>().user.value;
    Widget tile(IconData icon, String title, String subtitle, String route) => Card(
          child: ListTile(
            leading: CircleAvatar(child: Icon(icon)),
            title: Text(title),
            subtitle: Text(subtitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Get.toNamed(route),
          ),
        );
    return Scaffold(
      appBar: AppBar(title: Text('partner_area'.tr)),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        if (u != null && !u.isVerified)
          Card(
            color: Colors.orange.shade50,
            child: ListTile(
              leading: const Icon(Icons.hourglass_top, color: Colors.orange),
              title: Text('Verification: ${u.verification}'),
              subtitle: const Text('Add your CNIC and payout account in Edit profile. Listings go live after approval.'),
              onTap: () => Get.toNamed(Routes.editProfile),
            ),
          ),
        if (u?.isHost ?? false) ...[
          tile(Icons.hotel, 'my_hotels'.tr, 'Add hotels, rooms, prices and block dates', Routes.hostHotels),
          tile(Icons.qr_code_scanner, 'check_in'.tr, 'Scan the guest\'s booking QR on arrival', Routes.scanCheckIn),
        ],
        if (u?.isDriver ?? false)
          tile(Icons.directions_car, 'driver_mode'.tr, 'Go online, ride requests, vehicles (and rent them out) and fixed routes', Routes.driver),
        if (u?.isGuide ?? false) ...[
          tile(Icons.tour, 'my_tours'.tr, 'Publish and edit your tours', Routes.guideTours),
          tile(Icons.qr_code_scanner, 'check_in'.tr, 'Scan the traveler\'s booking QR at the start', Routes.scanCheckIn),
        ],
        tile(Icons.local_offer_outlined, 'my_offers'.tr, 'Discounts and deals on your listings', Routes.myOffers),
        if ((u?.isHost ?? false) || (u?.isGuide ?? false) || (u?.isDriver ?? false))
          tile(Icons.rate_review_outlined, 'reviews_replies'.tr, 'Read what travelers said and reply', Routes.partnerReviews),
        tile(Icons.inbox, 'incoming_bookings'.tr, 'Confirm, reject and complete bookings', Routes.partnerBookings),
        tile(Icons.account_balance_wallet, 'earnings'.tr, 'Gross, commission and monthly net', Routes.earnings),
      ]),
    );
  }
}
