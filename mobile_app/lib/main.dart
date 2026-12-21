import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';

import 'app/bindings/initial_binding.dart';
import 'app/flavor.dart';
import 'app/routes/app_pages.dart';
import 'app/routes/app_routes.dart';
import 'app/theme/app_theme.dart';
import 'app/translations/app_translations.dart';
import 'core/map/tile_cache.dart';
import 'core/storage/local_storage.dart';

/// Traveler / partner app ("Skardu Travel"). The staff app starts from `main_admin.dart`.
Future<void> main() => bootstrap(Flavor.user);

/// Shared start-up for both apps.
Future<void> bootstrap(Flavor flavor) async {
  WidgetsFlutterBinding.ensureInitialized();
  AppFlavor.current = flavor;
  await LocalStorage.init();
  await TileCache.init();
  runApp(const SkarduTravelApp());
}

class SkarduTravelApp extends StatelessWidget {
  const SkarduTravelApp({super.key});

  @override
  Widget build(BuildContext context) {
    final storage = LocalStorage();
    final dark = storage.read('dark_mode');
    final seed = AppFlavor.isAdmin ? AppTheme.adminSeed : AppTheme.seed;
    return GetMaterialApp(
      title: AppFlavor.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(seedColor: seed),
      darkTheme: AppTheme.dark(seedColor: seed),
      themeMode: dark == true ? ThemeMode.dark : (dark == false ? ThemeMode.light : ThemeMode.system),
      translations: AppTranslations(),
      locale: AppTranslations.fromCode(storage.read(AppTranslations.storageKey)?.toString()),
      fallbackLocale: AppTranslations.english,
      supportedLocales: const [AppTranslations.english, AppTranslations.urdu],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      initialBinding: InitialBinding(),
      initialRoute: Routes.splash,
      getPages: AppPages.pages,
      defaultTransition: Transition.cupertino,
    );
  }
}
