import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';

import '../network/api_client.dart';
import '../map/tile_cache.dart';
import '../utils/location.dart';

/// Small OSM map where the user drops a pin: tap anywhere to move it, or drag the pin.
/// "Use my location" moves it to the GPS position.
class MapPinPicker extends StatefulWidget {
  const MapPinPicker({super.key, required this.value, required this.onChanged, this.height = 260});

  final LatLng? value;
  final ValueChanged<LatLng> onChanged;
  final double height;

  @override
  State<MapPinPicker> createState() => _MapPinPickerState();
}

class _MapPinPickerState extends State<MapPinPicker> {
  final _map = MapController();
  bool _locating = false;

  LatLng get _center => widget.value ?? const LatLng(LocationHelper.skarduLat, LocationHelper.skarduLng);

  Future<void> _useMyLocation() async {
    setState(() => _locating = true);
    final p = await LocationHelper.current();
    if (!mounted) return;
    setState(() => _locating = false);
    if (p == null) {
      Get.snackbar('Location', 'Could not get your location. Tap the map instead.');
      return;
    }
    final ll = LatLng(p.latitude, p.longitude);
    widget.onChanged(ll);
    try {
      _map.move(ll, 15);
    } catch (_) {}
  }

  void _drag(DragUpdateDetails d) {
    final v = widget.value;
    if (v == null) return;
    final camera = _map.camera;
    final offset = camera.latLngToScreenOffset(v) + d.delta;
    widget.onChanged(camera.screenOffsetToLatLng(offset));
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.value;
    final scheme = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          height: widget.height,
          child: FlutterMap(
            mapController: _map,
            options: MapOptions(
              initialCenter: _center,
              initialZoom: v == null ? 10 : 14,
              minZoom: 5,
              maxZoom: 18,
              onTap: (_, ll) => widget.onChanged(ll),
            ),
            children: [
              TileLayer(
                urlTemplate: ApiConfig.tileUrl,
                userAgentPackageName: ApiConfig.userAgentPackageName,
                tileProvider: CachedTileProvider(),
                maxNativeZoom: 19,
              ),
              if (v != null)
                MarkerLayer(markers: [
                  Marker(
                    point: v,
                    width: 48,
                    height: 48,
                    alignment: Alignment.topCenter,
                    child: GestureDetector(
                      onPanUpdate: _drag,
                      child: Icon(Icons.location_on, size: 48, color: scheme.error),
                    ),
                  ),
                ]),
            ],
          ),
        ),
      ),
      const SizedBox(height: 6),
      Row(children: [
        Expanded(
          child: Text(
            v == null ? 'tap_map_to_pin'.tr : '${v.latitude.toStringAsFixed(5)}, ${v.longitude.toStringAsFixed(5)}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        TextButton.icon(
          onPressed: _locating ? null : _useMyLocation,
          icon: _locating
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.my_location),
          label: Text('use_my_location'.tr),
        ),
      ]),
    ]);
  }
}
