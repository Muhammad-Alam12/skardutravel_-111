import 'package:flutter/material.dart';

import '../network/api_client.dart';

/// Network image with a neutral placeholder; handles relative /uploads urls.
class AppNetworkImage extends StatelessWidget {
  const AppNetworkImage(this.url, {super.key, this.height, this.width, this.fit = BoxFit.cover, this.radius = 12});

  final String? url;
  final double? height;
  final double? width;
  final BoxFit fit;
  final double radius;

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
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: (u == null || u.isEmpty)
          ? placeholder
          : Image.network(
              ApiConfig.resolveUrl(u),
              height: height,
              width: width,
              fit: fit,
              errorBuilder: (_, __, ___) => placeholder,
            ),
    );
  }
}
