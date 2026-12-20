import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/widgets/app_network_image.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';

import '../../domain/entities/search_results.dart';
import '../controllers/search_controller.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final c = Get.find<GlobalSearchController>();
  late final _text = TextEditingController(text: c.query.value);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _use(String q) {
    _text.text = q;
    c.run(q);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _text,
          autofocus: true,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'search_hint'.tr,
            suffixIcon: IconButton(
              icon: const Icon(Icons.clear),
              onPressed: () {
                _text.clear();
                c.onChanged('');
              },
            ),
          ),
          onChanged: c.onChanged,
          onSubmitted: c.run,
        ),
      ),
      body: Obx(() {
        final res = c.results.value;
        if (c.loading.value) return const LoadingView();
        if (c.error.value != null) return ErrorView(message: c.error.value!);
        if (res == null) return _suggestions(context);
        if (res.isEmpty) return EmptyView(message: 'no_results'.tr, icon: Icons.search_off);
        return _results(context, res);
      }),
    );
  }

  Widget _suggestions(BuildContext context) => ListView(padding: const EdgeInsets.all(12), children: [
        if (c.recent.isNotEmpty) ...[
          Row(children: [
            Expanded(child: Text('recent_searches'.tr, style: Theme.of(context).textTheme.titleSmall)),
            TextButton(onPressed: c.clearRecent, child: const Text('Clear')),
          ]),
          ...c.recent.map((q) => ListTile(
                dense: true,
                leading: const Icon(Icons.history),
                title: Text(q),
                onTap: () => _use(q),
              )),
        ],
        if (c.trending.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text('trending'.tr, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: c.trending
                .map((q) => ActionChip(avatar: const Icon(Icons.trending_up, size: 16), label: Text(q), onPressed: () => _use(q)))
                .toList(),
          ),
        ],
      ]);

  Widget _results(BuildContext context, SearchResults r) {
    final children = <Widget>[];
    if (r.offline) {
      children.add(Card(
        color: Colors.orange.shade50,
        child: const ListTile(
          leading: Icon(Icons.cloud_off, color: Colors.orange),
          title: Text('Offline results from your downloaded data'),
        ),
      ));
    }
    void section(String title, List<Widget> tiles) {
      if (tiles.isEmpty) return;
      children.add(SectionHeader(title));
      children.addAll(tiles);
    }

    section('hotels'.tr, r.hotels
        .map((h) => ListTile(
              leading: AppNetworkImage(h.cover, width: 48, height: 48),
              title: Text(h.name),
              subtitle: Text([h.city ?? '', if (h.distanceKm != null) Fmt.km(h.distanceKm), if (h.fromPrice != null) '${Fmt.pkr(h.fromPrice!)}/night']
                  .where((s) => s.isNotEmpty)
                  .join(' · ')),
              onTap: () => Get.toNamed(Routes.hotelDetail, arguments: h),
            ))
        .toList());
    section('Places', r.places
        .map((p) => ListTile(
              leading: AppNetworkImage(p.cover, width: 48, height: 48),
              title: Text(p.name),
              subtitle: Text([p.category.replaceAll('_', ' '), if (p.distanceKm != null) Fmt.km(p.distanceKm)].join(' · ')),
              onTap: () => Get.toNamed(Routes.placeDetail, arguments: p),
            ))
        .toList());
    section('treks'.tr, r.treks
        .map((t) => ListTile(
              leading: const CircleAvatar(child: Icon(Icons.hiking)),
              title: Text(t.name),
              subtitle: Text('${t.difficulty} · ${t.days} day(s)${t.maxAltitudeM != null ? ' · ${t.maxAltitudeM} m' : ''}'),
              onTap: () => Get.toNamed(Routes.trekDetail, arguments: t),
            ))
        .toList());
    section('tours'.tr, r.tours
        .map((t) => ListTile(
              leading: AppNetworkImage(t.cover, width: 48, height: 48),
              title: Text(t.title),
              subtitle: Text('${t.days} day(s) · ${Fmt.pkr(t.pricePerPerson)}/person'),
              onTap: () => Get.toNamed(Routes.tourDetail, arguments: t),
            ))
        .toList());
    section('rides'.tr, r.routes
        .map((rt) => ListTile(
              leading: const CircleAvatar(child: Icon(Icons.directions_car)),
              title: Text('${rt.fromName} → ${rt.toName}'),
              subtitle: Text([Fmt.pkr(rt.fare), if (rt.driverName != null) rt.driverName!].join(' · ')),
              onTap: () => Get.toNamed(Routes.rides),
            ))
        .toList());
    return ListView(padding: const EdgeInsets.only(bottom: 24), children: children);
  }
}
