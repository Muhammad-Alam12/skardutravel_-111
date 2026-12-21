import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../network/api_client.dart';
import 'skeleton.dart';

/// Network image cached on disk (opens instantly the second time), with a shimmer while it loads,
/// a neutral placeholder when there is no picture, and support for relative /uploads urls.
/// Images are decoded at the size they are shown, which keeps long lists smooth.
class AppNetworkImage extends StatelessWidget {
  const AppNetworkImage(this.url, {super.key, this.height, this.width, this.fit = BoxFit.cover, this.radius = 12});

  final String? url;
  final double? height;
  final double? width;
  final BoxFit fit;
  final double radius;

  /// `flutter test` has no plugins (disk cache), so tests fall back to a plain network image.
  static final bool _testing = !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final placeholder = Container(
      height: height,
      width: width,
      color: scheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Icon(Icons.landscape_outlined, color: scheme.outline, size: 32),
    );
    final u = url;
    if (u == null || u.isEmpty) return ClipRRect(borderRadius: BorderRadius.circular(radius), child: placeholder);
    final src = ApiConfig.resolveUrl(u);
    final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 2;
    final cacheW = (width != null && width!.isFinite) ? (width! * dpr).round() : null;
    final cacheH = (cacheW == null && height != null && height!.isFinite) ? (height! * dpr).round() : null;
    final Widget image = _testing
        ? Image.network(src, height: height, width: width, fit: fit, errorBuilder: (_, __, ___) => placeholder)
        : CachedNetworkImage(
            imageUrl: src,
            height: height,
            width: width,
            fit: fit,
            memCacheWidth: cacheW,
            memCacheHeight: cacheH,
            fadeInDuration: const Duration(milliseconds: 180),
            placeholder: (_, __) => Skeleton(height: height, width: width, radius: 0),
            errorWidget: (_, __, ___) => placeholder,
          );
    return ClipRRect(borderRadius: BorderRadius.circular(radius), child: image);
  }
}

/// Cached image provider for avatars and backgrounds.
ImageProvider appImageProvider(String url) => CachedNetworkImageProvider(ApiConfig.resolveUrl(url));
