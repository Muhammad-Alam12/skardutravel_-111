import 'dart:io';

import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:skardu_travel/core/network/api_client.dart';
import 'package:skardu_travel/core/usecase/usecase.dart';
import 'package:skardu_travel/core/widgets/snack.dart';
import 'package:skardu_travel/features/hotels/domain/entities/hotel.dart';
import 'package:skardu_travel/features/hotels/domain/repositories/hotels_repository.dart';
import 'package:skardu_travel/features/hotels/domain/usecases/hotel_usecases.dart';

import 'editors.dart';

/// Host tools: list, create and edit hotels; rooms; block dates.
class HostHotelsController extends GetxController implements HotelEditor {
  HostHotelsController(this._mine, this._repo, this._api);
  final GetMyHotels _mine;
  final HotelsRepository _repo;
  final ApiClient _api;

  final hotels = <Hotel>[].obs;
  final loading = false.obs;
  @override
  final saving = false.obs;
  final error = RxnString();

  @override
  bool get isAdmin => false;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    loading.value = true;
    error.value = null;
    final r = await _mine(const NoParams());
    loading.value = false;
    r.fold((f) => error.value = f.message, hotels.assignAll);
  }

  Hotel? byId(int id) => hotels.firstWhereOrNull((h) => h.id == id);

  /// Picks a photo and uploads it; returns the stored url.
  @override
  Future<String?> uploadPhoto() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 70, maxWidth: 1600);
    if (x == null) return null;
    try {
      return await _api.upload(File(x.path));
    } catch (_) {
      Snack.error('Photo upload failed');
      return null;
    }
  }

  @override
  Future<bool> saveHotel(Map<String, dynamic> body, {int? id}) async {
    saving.value = true;
    final r = id == null ? await _repo.createHotel(body) : await _repo.updateHotel(id, body);
    saving.value = false;
    return r.fold((f) {
      Snack.error(f.message);
      return false;
    }, (_) {
      Snack.ok(id == null ? 'Hotel submitted for review' : 'Hotel updated');
      load();
      return true;
    });
  }

  Future<bool> addRoom(int hotelId, Map<String, dynamic> body) async {
    saving.value = true;
    final r = await _repo.addRoom(hotelId, body);
    saving.value = false;
    return r.fold((f) {
      Snack.error(f.message);
      return false;
    }, (_) {
      Snack.ok('Room added');
      load();
      return true;
    });
  }

  Future<void> deleteRoom(Room room) async {
    final r = await _repo.deleteRoom(room.id);
    r.fold((f) => Snack.error(f.message), (_) => load());
  }

  /// Blocks [count] rooms on every day from [start] to [end] (inclusive), e.g. for walk-in guests.
  Future<bool> blockDates(Room room, DateTime start, DateTime end, int count) async {
    final days = <DateTime>[];
    for (var d = DateTime(start.year, start.month, start.day); !d.isAfter(end); d = d.add(const Duration(days: 1))) {
      days.add(d);
    }
    final r = await _repo.blockRoom(room.id, days, count);
    return r.fold((f) {
      Snack.error(f.message);
      return false;
    }, (_) {
      Snack.ok('${days.length} day(s) blocked for ${room.name}');
      return true;
    });
  }
}
