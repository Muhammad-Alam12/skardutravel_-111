import 'package:skardu_travel/core/network/api_client.dart';
import 'dart:async';

import 'package:get/get.dart';
import 'package:skardu_travel/core/map/tile_cache.dart';
import 'package:skardu_travel/core/storage/local_storage.dart';
import 'package:skardu_travel/core/usecase/usecase.dart';
import 'package:skardu_travel/core/widgets/snack.dart';

import '../../domain/entities/map_entities.dart';
import '../../domain/usecases/map_usecases.dart';

/// Downloads map tiles for a region plus the region's data (/api/sync) for offline use.
class OfflineRegionsController extends GetxController {
  OfflineRegionsController(this._regions, this._sync, this._storage);
  final GetRegions _regions;
  final SyncOfflineData _sync;
  final LocalStorage _storage;

  final regions = <Region>[].obs;
  final downloaded = <int>[].obs;
  final progress = <int, double>{}.obs;
  final loading = false.obs;
  final error = RxnString();
  final cacheMb = 0.0.obs;
  final lastSync = RxnString();
  final maxZoom = 13.obs;

  @override
  void onInit() {
    super.onInit();
    downloaded.assignAll(_storage.downloadedRegions);
    lastSync.value = _storage.lastSyncTime;
    load();
    _updateSize();
  }

  Future<void> load() async {
    loading.value = true;
    error.value = null;
    final r = await _regions(const NoParams());
    loading.value = false;
    r.fold((f) => error.value = f.message, regions.assignAll);
  }

  Future<void> _updateSize() async => cacheMb.value = (await TileCache.sizeBytes()) / (1024 * 1024);

  int estimateTiles(Region r) => TileCache.countTiles(r.minLat, r.minLng, r.maxLat, r.maxLng, 8, maxZoom.value);

  Future<void> download(Region r) async {
    if (progress.containsKey(r.id)) return;
    progress[r.id] = 0;
    // 1) data for offline search & map
    final s = await _sync(r.id);
    s.fold((f) => Snack.error('Data sync failed: ${f.message}'), (sum) {
      lastSync.value = sum.serverTime;
    });
    // 2) map tiles. OSM's public tile server forbids bulk downloads, so only
    // pre-download from your own tile server (--dart-define=TILE_URL=...).
    // Tiles you browse online are still cached for offline use.
    if (ApiConfig.tileUrl.contains('tile.openstreetmap.org')) {
      progress.remove(r.id);
      Snack.info('Region data saved offline. Set your own TILE_URL to pre-download map tiles.');
      return;
    }
    if (!TileCache.enabled) {
      progress.remove(r.id);
      Snack.error('Tile storage not available on this device');
      return;
    }
    await for (final p in TileCache.downloadRegion(
      minLat: r.minLat,
      minLng: r.minLng,
      maxLat: r.maxLat,
      maxLng: r.maxLng,
      maxZoom: maxZoom.value,
    )) {
      progress[r.id] = p;
    }
    progress.remove(r.id);
    await _storage.markRegionDownloaded(r.id);
    downloaded.assignAll(_storage.downloadedRegions);
    await _updateSize();
    Snack.ok('${r.name} is ready offline');
  }

  Future<void> syncAll() async {
    final r = await _sync(null);
    r.fold((f) => Snack.error(f.message), (s) {
      lastSync.value = s.serverTime;
      Snack.ok('Offline data updated: ${s.places} places, ${s.hotels} hotels, ${s.treks} treks');
    });
  }

  Future<void> clearTiles() async {
    await TileCache.clear();
    for (final id in List<int>.from(downloaded)) {
      await _storage.removeRegion(id);
    }
    downloaded.clear();
    await _updateSize();
  }
}
