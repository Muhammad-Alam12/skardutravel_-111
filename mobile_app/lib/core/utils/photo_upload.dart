import 'dart:io';

import 'package:image_picker/image_picker.dart';

import '../network/api_client.dart';
import '../widgets/snack.dart';

/// Picks one or more photos from the gallery and uploads each to POST /uploads.
/// Returns the stored urls (failed uploads are skipped with a message).
class PhotoUpload {
  PhotoUpload._();

  static Future<List<String>> pickAndUpload(ApiClient api, {bool multiple = true}) async {
    final picker = ImagePicker();
    final files = <XFile>[];
    if (multiple) {
      files.addAll(await picker.pickMultiImage(imageQuality: 70, maxWidth: 1600));
    } else {
      final x = await picker.pickImage(source: ImageSource.gallery, imageQuality: 70, maxWidth: 1600);
      if (x != null) files.add(x);
    }
    final urls = <String>[];
    for (final x in files) {
      try {
        urls.add(await api.upload(File(x.path)));
      } catch (_) {
        Snack.error('Photo upload failed');
      }
    }
    return urls;
  }
}
