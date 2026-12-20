// Widget smoke tests. (Keeping this file also stops `flutter create .` in CI
// from generating its default counter-app test, which would not compile here.)
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/app/routes/app_pages.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/app/theme/app_theme.dart';
import 'package:skardu_travel/app/translations/app_translations.dart';
import 'package:skardu_travel/core/widgets/badge_chips.dart';
import 'package:skardu_travel/core/widgets/simple_markdown.dart';
import 'package:skardu_travel/features/home/presentation/widgets/tool_grid.dart';

Widget _app(Widget child, {Locale locale = AppTranslations.english}) => GetMaterialApp(
      theme: AppTheme.light(),
      translations: AppTranslations(),
      locale: locale,
      fallbackLocale: AppTranslations.english,
      home: Scaffold(body: SingleChildScrollView(child: child)),
    );

void main() {
  tearDown(Get.reset);

  testWidgets('tool grid shows translated labels', (tester) async {
    await tester.pumpWidget(_app(const ToolGrid()));
    expect(find.text('Hotels'), findsOneWidget);
    expect(find.text('Phrasebook'), findsOneWidget);
    expect(find.byType(InkWell), findsNWidgets(ToolGrid.items.length));
  });

  testWidgets('tool grid switches to Urdu', (tester) async {
    await tester.pumpWidget(_app(const ToolGrid(), locale: AppTranslations.urdu));
    expect(find.text('ہوٹل'), findsOneWidget);
  });

  testWidgets('markdown renders headings and bullets', (tester) async {
    await tester.pumpWidget(_app(const SimpleMarkdown('# Altitude\n- Drink **water**\n1. Climb slowly')));
    expect(find.text('Altitude', findRichText: true), findsOneWidget);
    expect(find.text('•'), findsOneWidget);
    expect(find.text('1.'), findsOneWidget);
  });

  testWidgets('badge chips', (tester) async {
    await tester.pumpWidget(_app(const BadgeChips(['verified', 'top_guide'])));
    expect(find.text('top guide'), findsOneWidget);
    expect(find.byIcon(Icons.verified), findsOneWidget);
  });

  test('every route is registered exactly once', () {
    final names = AppPages.pages.map((p) => p.name).toList();
    expect(names.toSet().length, names.length);
    for (final r in [Routes.splash, Routes.shell, Routes.chat, Routes.planner, Routes.scanCheckIn, Routes.lostFound]) {
      expect(names, contains(r));
    }
  });
}
