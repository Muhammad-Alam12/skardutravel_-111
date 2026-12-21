import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../controllers/offers_store.dart';
import '../widgets/offer_widgets.dart';

/// All live deals: hotels, rental cars, tours and app-wide offers.
class OffersPage extends StatefulWidget {
  const OffersPage({super.key});

  @override
  State<OffersPage> createState() => _OffersPageState();
}

class _OffersPageState extends State<OffersPage> {
  final store = Get.find<OffersStore>();
  String? _type;

  static const _types = ['hotel', 'vehicle', 'tour', 'general'];

  @override
  void initState() {
    super.initState();
    store.load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('offers'.tr)),
      body: Column(children: [
        SizedBox(
          height: 52,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), children: [
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ChoiceChip(label: Text('all'.tr), selected: _type == null, onSelected: (_) => setState(() => _type = null)),
            ),
            ..._types.map((t) => Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(label: Text('offer_$t'.tr), selected: _type == t, onSelected: (_) => setState(() => _type = t)),
                )),
          ]),
        ),
        Expanded(
          child: Obx(() {
            if (store.loading.value && store.offers.isEmpty) return const LoadingView();
            if (store.error.value != null && store.offers.isEmpty) return ErrorView(message: store.error.value!, onRetry: store.load);
            final list = store.offers.where((o) => o.isLive && (_type == null || o.targetType == _type)).toList();
            if (list.isEmpty) return EmptyView(message: 'no_offers'.tr, icon: Icons.local_offer_outlined);
            return RefreshIndicator(
              onRefresh: () => ApiCache.forceNetwork(store.load),
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: list.length,
                itemBuilder: (_, i) => OfferCard(list[i]),
              ),
            );
          }),
        ),
      ]),
    );
  }
}
