import 'dart:io';

import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:skardu_travel/core/widgets/snack.dart';
import 'package:skardu_travel/features/places/domain/entities/place.dart';

import '../../domain/entities/new_place.dart';
import '../../domain/repositories/my_places_repository.dart';
import '../../domain/usecases/my_places_usecases.dart';

/// "Add a place" (and edit one of my places). The page binds text fields to the plain fields here.
class AddPlaceController extends GetxController {
  AddPlaceController(this._submit, this._repo, {this.editing});
  final SubmitPlace _submit;
  final MyPlacesRepository _repo;

  /// The place being edited, or null for a new one.
  final Place? editing;

  String name = '';
  final category = 'attraction'.obs;
  String description = '';
  String address = '';
  String entryFee = '';
  String openingHours = '';
  final pin = Rxn<LatLng>();
  final photos = <String>[].obs;
  final uploading = false.obs;
  final saving = false.obs;
  final error = RxnString();

  bool get isEdit => editing != null;

  @override
  void onInit() {
    super.onInit();
    final p = editing;
    if (p != null) {
      name = p.name;
      category.value = NewPlace.categories.contains(p.category) ? p.category : 'other';
      description = p.description ?? '';
      address = p.address ?? '';
      entryFee = p.entryFee == null ? '' : p.entryFee!.toStringAsFixed(0);
      openingHours = p.openingHours ?? '';
      pin.value = LatLng(p.lat, p.lng);
      photos.assignAll(p.photos);
    }
  }

  NewPlace get input => NewPlace(
        name: name,
        category: category.value,
        description: description,
        address: address,
        lat: pin.value?.latitude,
        lng: pin.value?.longitude,
        regionId: editing?.regionId,
        photos: photos.toList(),
        entryFee: entryFee.trim().isEmpty ? null : double.tryParse(entryFee.trim()),
        openingHours: openingHours,
      );

  Future<void> addPhotos() async {
    final files = await ImagePicker().pickMultiImage(imageQuality: 70, maxWidth: 1600);
    if (files.isEmpty) return;
    uploading.value = true;
    for (final x in files) {
      (await _repo.uploadPhoto(File(x.path))).fold((f) => Snack.error('Photo upload failed: ${f.message}'), photos.add);
    }
    uploading.value = false;
  }

  /// Returns the saved place, or null (with [error] set) when invalid or the server refused.
  Future<Place?> save() async {
    error.value = null;
    if (entryFee.trim().isNotEmpty && double.tryParse(entryFee.trim()) == null) {
      error.value = 'Entry fee must be a number';
      return null;
    }
    saving.value = true;
    final r = await _submit(SavePlaceParams(input, id: editing?.id));
    saving.value = false;
    return r.fold((f) {
      error.value = f.message;
      return null;
    }, (p) => p);
  }
}
