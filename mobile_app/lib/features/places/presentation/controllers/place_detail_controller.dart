import 'dart:io';

import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/widgets/snack.dart';
import 'package:skardu_travel/features/extras/domain/entities/extras_entities.dart';
import 'package:skardu_travel/features/extras/domain/repositories/extras_repository.dart';
import 'package:skardu_travel/features/extras/domain/usecases/extras_usecases.dart';
import 'package:skardu_travel/features/home/presentation/controllers/shell_controller.dart';
import 'package:skardu_travel/features/map/presentation/controllers/travel_map_controller.dart';

import '../../domain/entities/place.dart';
import '../../domain/usecases/place_usecases.dart';

class PlaceDetailController extends GetxController {
  PlaceDetailController(this._getPlace, this._season, this._weather, this._posts, this._extras);
  final GetPlace _getPlace;
  final GetPlaceSeason _season;
  final GetWeather _weather;
  final GetPlacePosts _posts;
  final ExtrasRepository _extras;

  final place = Rxn<Place>();
  final season = Rxn<PlaceSeason>();
  final weather = Rxn<Weather>();
  final posts = <TravelerPost>[].obs;
  final error = RxnString();
  final posting = false.obs;

  @override
  void onInit() {
    super.onInit();
    final a = Get.arguments;
    if (a is Place) {
      place.value = a;
      _loadExtras(a);
    }
    _id = a is Place ? a.id : (a is int ? a : 0);
    load();
  }

  int _id = 0;

  /// (Re)loads the place; extras (season, weather, posts) load once it is known.
  Future<void> load() async {
    if (_id <= 0) {
      if (place.value == null) error.value = 'Place not found';
      return;
    }
    error.value = null;
    final r = await _getPlace(_id);
    r.fold((f) {
      if (place.value == null) error.value = f.message;
    }, (p) {
      final first = place.value == null;
      place.value = p;
      if (first) _loadExtras(p);
    });
  }

  void _loadExtras(Place p) {
    _season(p.id).then((r) => r.fold((_) {
          if (p.bestMonths.isNotEmpty) season.value = PlaceSeason(bestMonths: p.bestMonths, note: p.seasonNote);
        }, (s) => season.value = s));
    _weather(LatLngParams(p.lat, p.lng)).then((r) => r.fold((_) {}, (w) => weather.value = w));
    loadPosts();
  }

  Future<void> loadPosts() async {
    final p = place.value;
    if (p == null) return;
    final r = await _posts(p.id);
    r.fold((_) {}, posts.assignAll);
  }

  Future<File?> pickPhoto() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 70, maxWidth: 1600);
    return x == null ? null : File(x.path);
  }

  Future<bool> addPost(String body, File? photo) async {
    final p = place.value;
    if (p == null) return false;
    if (body.trim().length < 2) {
      Snack.error('Write a short tip first');
      return false;
    }
    posting.value = true;
    final r = await _extras.addPost(p.id, body: body.trim(), kind: photo == null ? 'tip' : 'photo', photo: photo);
    posting.value = false;
    return r.fold((f) {
      Snack.error(f.message);
      return false;
    }, (_) {
      Snack.ok('Thanks! Your post will appear after a quick review.');
      loadPosts();
      return true;
    });
  }

  /// Opens the Map tab with a route to this place.
  void directions() {
    final p = place.value;
    if (p == null) return;
    Get.until((r) => r.settings.name == Routes.shell || r.isFirst);
    if (Get.isRegistered<ShellController>()) Get.find<ShellController>().go(ShellController.mapTab);
    if (Get.isRegistered<TravelMapController>()) {
      final map = Get.find<TravelMapController>();
      map.select(p);
      map.routeTo(p);
    }
  }
}
