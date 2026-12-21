import 'dart:io';

import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:skardu_travel/core/usecase/usecase.dart';
import 'package:skardu_travel/core/widgets/snack.dart';

import '../../domain/entities/extras_entities.dart';
import '../../domain/repositories/extras_repository.dart';
import '../../domain/usecases/extras_usecases.dart';

/// Simple list loader used by the read-only tool pages.
abstract class ListLoader<T> extends GetxController {
  final items = <T>[].obs;
  final loading = false.obs;
  final error = RxnString();

  Future<List<T>?> fetch();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    loading.value = true;
    error.value = null;
    try {
      final list = await fetch();
      if (list != null) items.assignAll(list);
    } finally {
      loading.value = false;
    }
  }
}

class GuidesController extends ListLoader<InfoGuide> {
  GuidesController(this._guides);
  final GetGuides _guides;
  final category = RxnString();

  List<String> get categories => items.map((g) => g.category).toSet().toList()..sort();
  List<InfoGuide> get visible => category.value == null ? items : items.where((g) => g.category == category.value).toList();

  @override
  Future<List<InfoGuide>?> fetch() async =>
      (await _guides(const NoParams())).fold((f) {
        error.value = f.message;
        return null;
      }, (l) => l);
}

class GuideDetailController extends GetxController {
  GuideDetailController(this._guide);
  final GetGuide _guide;

  final guide = Rxn<InfoGuide>();
  final error = RxnString();

  @override
  void onInit() {
    super.onInit();
    final a = Get.arguments;
    if (a is InfoGuide) guide.value = a;
    _slug = a is InfoGuide ? a.slug : a?.toString() ?? '';
    load();
  }

  String _slug = '';

  Future<void> load() async {
    if (_slug.isEmpty) {
      error.value = 'Guide not found';
      return;
    }
    error.value = null;
    final r = await _guide(_slug);
    r.fold((f) {
      if (guide.value == null) error.value = f.message;
    }, (g) => guide.value = g);
  }
}

class EventsController extends ListLoader<TravelEvent> {
  EventsController(this._events);
  final GetEvents _events;
  final month = RxnInt();

  @override
  Future<List<TravelEvent>?> fetch() async =>
      (await _events(month.value)).fold((f) {
        error.value = f.message;
        return null;
      }, (l) => l);

  void setMonth(int? m) {
    month.value = m;
    load();
  }
}

class PhrasebookController extends ListLoader<Phrase> {
  PhrasebookController(this._phrases);
  final GetPhrasebook _phrases;
  final query = ''.obs;

  List<Phrase> get visible {
    final q = query.value.toLowerCase();
    if (q.isEmpty) return items;
    return items.where((p) => p.english.toLowerCase().contains(q) || p.urdu.contains(q)).toList();
  }

  @override
  Future<List<Phrase>?> fetch() async =>
      (await _phrases(const NoParams())).fold((f) {
        error.value = f.message;
        return null;
      }, (l) => l);
}

class LostFoundController extends ListLoader<LostFoundItem> {
  LostFoundController(this._list, this._repo);
  final GetLostFound _list;
  final ExtrasRepository _repo;
  final saving = false.obs;

  @override
  Future<List<LostFoundItem>?> fetch() async =>
      (await _list(const NoParams())).fold((f) {
        error.value = f.message;
        return null;
      }, (l) => l);

  Future<File?> pickPhoto() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 70, maxWidth: 1600);
    return x == null ? null : File(x.path);
  }

  Future<bool> add(Map<String, dynamic> body, File? photo) async {
    saving.value = true;
    final r = await _repo.addLostFound(body, photo: photo);
    saving.value = false;
    return r.fold((f) {
      Snack.error(f.message);
      return false;
    }, (_) {
      Snack.ok('Posted. We hope it finds its way home!');
      load();
      return true;
    });
  }

  Future<void> resolve(LostFoundItem item) async {
    final r = await _repo.resolveLostFound(item.id);
    r.fold((f) => Snack.error(f.message), (_) => load());
  }
}
