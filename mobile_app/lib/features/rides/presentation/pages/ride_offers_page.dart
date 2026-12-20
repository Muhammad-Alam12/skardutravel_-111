import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../controllers/ride_offers_controller.dart';

class RideOffersPage extends GetView<RideOffersController> {
  const RideOffersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final r = controller.request;
    return Scaffold(
      appBar: AppBar(title: const Text('Driver offers'), actions: [
        TextButton(onPressed: controller.cancel, child: const Text('Cancel request')),
      ]),
      body: Column(children: [
        ListTile(
          leading: const Icon(Icons.route),
          title: Text('${r.pickupName} → ${r.dropName}'),
          subtitle: Text('You offered ${Fmt.pkr(r.proposedFare)} · ${r.vehicleType} · ${r.passengers} passenger(s)'),
        ),
        const LinearProgressIndicator(minHeight: 2),
        Expanded(
          child: Obx(() {
            if (controller.loading.value && controller.offers.isEmpty) return const LoadingView();
            if (controller.offers.isEmpty) {
              return const EmptyView(message: 'Waiting for drivers to respond...', icon: Icons.hourglass_top);
            }
            return ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: controller.offers.length,
              itemBuilder: (_, i) {
                final o = controller.offers[i];
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(children: [
                      const CircleAvatar(child: Icon(Icons.person)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(o.driverName ?? 'Driver', style: const TextStyle(fontWeight: FontWeight.w700)),
                          if (o.driverRating > 0) RatingStars(rating: o.driverRating),
                          if (o.vehicle != null) Text(o.vehicle!.label),
                          if (o.message != null && o.message!.isNotEmpty) Text('"${o.message}"'),
                        ]),
                      ),
                      Column(children: [
                        Text(Fmt.pkr(o.fare), style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 6),
                        Obx(() => FilledButton(
                              onPressed: controller.busy.value || o.status != 'pending' ? null : () => controller.accept(o),
                              child: const Text('Accept'),
                            )),
                      ]),
                    ]),
                  ),
                );
              },
            );
          }),
        ),
      ]),
    );
  }
}
