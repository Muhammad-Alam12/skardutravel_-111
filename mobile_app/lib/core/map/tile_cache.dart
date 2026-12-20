import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:path_provider/path_provider.dart';

import '../network/api_client.dart';

/// Simple on-disk tile cache: tiles/{z}/{x}/{y}.png under the app support dir.
/// Every tile seen online is saved, and whole regions can be pre-downloaded.
class TileCache {
  TileCache._();

  static String? _root;
  static final Dio _dio = Dio(BaseOptions(
    responseType: ResponseType.bytes,
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 20),
    headers: {'User-Agent': '${ApiConfig.userAgentPackageName} (Skardu Travel mobile app)'},
  ));

  static Future<void> init() async {
    if (_root != null) return;
    try {
      final dir = await getApplicationSupportDirectory();
      _root = '${dir.path}${Platform.pathSeparator}tiles';
      await Directory(_root!).create(recursive: true);
    } catch (_) {
      _root = null; // tests / unsupported platforms: cache disabled
    }
  }

  static bool get enabled => _root != null;

  static File? fileFor(int z, int x, int y) {
    final root = _root;
    if (root == null) return null;
    return File('$root/$z/$x/$y.png');
  }

  static String urlFor(int z, int x, int y, [String template = ApiConfig.tileUrl]) => template
      .replaceAll('{z}', '$z')
      .replaceAll('{x}', '$x')
      .replaceAll('{y}', '$y')
      .replaceAll('{s}', 'a');

  static Future<Uint8List> fetch(int z, int x, int y) async {
    final res = await _dio.get<List<int>>(urlFor(z, x, y));
    final bytes = Uint8List.fromList(res.data ?? const []);
    final file = fileFor(z, x, y);
    if (file != null && bytes.isNotEmpty) {
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes, flush: false);
    }
    return bytes;
  }

  static Future<int> sizeBytes() async {
    final root = _root;
    if (root == null) return 0;
    var total = 0;
    final dir = Directory(root);
    if (!await dir.exists()) return 0;
    await for (final f in dir.list(recursive: true)) {
      if (f is File) total += await f.length();
    }
    return total;
  }

  static Future<void> clear() async {
    final root = _root;
    if (root == null) return;
    final dir = Directory(root);
    if (await dir.exists()) await dir.delete(recursive: true);
    await dir.create(recursive: true);
  }

  // ---------- slippy-map tile math
  static int lngToX(double lng, int z) => ((lng + 180.0) / 360.0 * (1 << z)).floor();

  static int latToY(double lat, int z) {
    final rad = lat * math.pi / 180.0;
    final n = (1 - math.log(math.tan(rad) + 1 / math.cos(rad)) / math.pi) / 2 * (1 << z);
    return n.floor();
  }

  static int countTiles(double minLat, double minLng, double maxLat, double maxLng, int minZ, int maxZ) {
    var count = 0;
    for (var z = minZ; z <= maxZ; z++) {
      final x0 = lngToX(minLng, z), x1 = lngToX(maxLng, z);
      final y0 = latToY(maxLat, z), y1 = latToY(minLat, z);
      count += (x1 - x0 + 1) * (y1 - y0 + 1);
    }
    return count;
  }

  /// Downloads all missing tiles of a bounding box. Polite: 2 at a time, max [maxTiles].
  static Stream<double> downloadRegion({
    required double minLat,
    required double minLng,
    required double maxLat,
    required double maxLng,
    int minZoom = 8,
    int maxZoom = 13,
    int maxTiles = 6000,
  }) async* {
    final coords = <List<int>>[];
    for (var z = minZoom; z <= maxZoom; z++) {
      final x0 = lngToX(minLng, z), x1 = lngToX(maxLng, z);
      final y0 = latToY(maxLat, z), y1 = latToY(minLat, z);
      for (var x = x0; x <= x1; x++) {
        for (var y = y0; y <= y1; y++) {
          coords.add([z, x, y]);
          if (coords.length >= maxTiles) break;
        }
      }
    }
    if (coords.isEmpty) {
      yield 1;
      return;
    }
    var done = 0;
    for (var i = 0; i < coords.length; i += 2) {
      final batch = coords.skip(i).take(2);
      await Future.wait(batch.map((c) async {
        final f = fileFor(c[0], c[1], c[2]);
        if (f != null && f.existsSync()) return;
        try {
          await fetch(c[0], c[1], c[2]);
        } catch (_) {}
      }));
      done += batch.length;
      yield done / coords.length;
    }
  }
}

/// flutter_map tile provider: disk first, network second (and the network result is cached).
class CachedTileProvider extends TileProvider {
  CachedTileProvider();

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    final file = TileCache.fileFor(coordinates.z, coordinates.x, coordinates.y);
    if (file != null && file.existsSync()) return FileImage(file);
    return CachedTileImage(coordinates.z, coordinates.x, coordinates.y);
  }
}

/// Image provider that downloads a tile and writes it to the cache.
@immutable
class CachedTileImage extends ImageProvider<CachedTileImage> {
  const CachedTileImage(this.z, this.x, this.y);

  final int z;
  final int x;
  final int y;

  @override
  Future<CachedTileImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture<CachedTileImage>(this);

  @override
  ImageStreamCompleter loadImage(CachedTileImage key, ImageDecoderCallback decode) =>
      MultiFrameImageStreamCompleter(codec: _load(decode), scale: 1);

  Future<ui.Codec> _load(ImageDecoderCallback decode) async {
    final bytes = await TileCache.fetch(z, x, y);
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    return decode(buffer);
  }

  @override
  bool operator ==(Object other) =>
      other is CachedTileImage && other.z == z && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(z, x, y);
}
