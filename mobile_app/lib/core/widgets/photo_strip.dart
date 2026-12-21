import 'package:flutter/material.dart';

import 'app_network_image.dart';

/// Horizontal list of photo urls with an "add" button; long-press or the x removes one.
class PhotoStrip extends StatelessWidget {
  const PhotoStrip({super.key, required this.photos, required this.onAdd, required this.onRemove, this.uploading = false});

  final List<String> photos;
  final VoidCallback onAdd;
  final ValueChanged<String> onRemove;
  final bool uploading;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 84,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          ...photos.map((p) => Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Stack(children: [
                  GestureDetector(onLongPress: () => onRemove(p), child: AppNetworkImage(p, width: 84, height: 84)),
                  Positioned(
                    right: 0,
                    top: 0,
                    child: InkWell(
                      onTap: () => onRemove(p),
                      child: const CircleAvatar(radius: 11, backgroundColor: Colors.black54, child: Icon(Icons.close, size: 14, color: Colors.white)),
                    ),
                  ),
                ]),
              )),
          SizedBox(
            width: 84,
            child: OutlinedButton(
              onPressed: uploading ? null : onAdd,
              child: uploading
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.add_a_photo_outlined),
            ),
          ),
        ]),
      );
}
