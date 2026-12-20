import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import 'package:skardu_travel/app/translations/app_translations.dart';
import 'package:skardu_travel/core/storage/local_storage.dart';
import 'package:skardu_travel/core/usecase/usecase.dart';
import 'package:skardu_travel/core/widgets/snack.dart';
import 'package:skardu_travel/features/auth/domain/entities/user.dart';
import 'package:skardu_travel/features/auth/domain/usecases/auth_usecases.dart';
import 'package:skardu_travel/features/auth/presentation/controllers/session_controller.dart';
import 'package:skardu_travel/features/extras/domain/entities/extras_entities.dart';
import 'package:skardu_travel/features/extras/domain/usecases/extras_usecases.dart';

/// Profile tab: user info, language, dark mode, referral and logout.
class ProfileController extends GetxController {
  ProfileController(this._session, this._update, this._referral, this._storage);
  final SessionController _session;
  final UpdateProfile _update;
  final GetReferral _referral;
  final LocalStorage _storage;

  final referral = Rxn<Referral>();
  final saving = false.obs;
  final language = 'en'.obs;
  final darkMode = RxnBool();

  Rxn<User> get user => _session.user;

  @override
  void onInit() {
    super.onInit();
    language.value = _storage.read(AppTranslations.storageKey)?.toString() ?? 'en';
    final d = _storage.read('dark_mode');
    darkMode.value = d is bool ? d : null;
    loadReferral();
    _session.refreshMe();
  }

  Future<void> loadReferral() async {
    final r = await _referral(const NoParams());
    r.fold((_) {}, (v) => referral.value = v);
  }

  Future<void> setLanguage(String code) async {
    language.value = code;
    await _storage.write(AppTranslations.storageKey, code);
    await Get.updateLocale(AppTranslations.fromCode(code));
  }

  Future<void> setDarkMode(bool? dark) async {
    darkMode.value = dark;
    if (dark == null) {
      await _storage.remove('dark_mode');
      Get.changeThemeMode(ThemeMode.system);
    } else {
      await _storage.write('dark_mode', dark);
      Get.changeThemeMode(dark ? ThemeMode.dark : ThemeMode.light);
    }
  }

  Future<void> shareReferral() async {
    final code = referral.value?.code;
    if (code == null || code.isEmpty) return;
    await SharePlus.instance.share(ShareParams(
      text: 'Join me on Skardu Travel - hotels, rides and tours in Gilgit-Baltistan. '
          'Use my referral code $code when you sign up.',
      subject: 'Skardu Travel invite',
    ));
  }

  Future<bool> save(Map<String, dynamic> fields) async {
    saving.value = true;
    final r = await _update(fields);
    saving.value = false;
    return r.fold((f) {
      Snack.error(f.message);
      return false;
    }, (u) {
      _session.updateUser(u);
      Snack.ok('Profile saved');
      return true;
    });
  }

  Future<void> logout() => _session.logout();
}
