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
import 'package:skardu_travel/core/widgets/state_views.dart';
import 'package:skardu_travel/features/home/presentation/widgets/tool_grid.dart';
import 'package:skardu_travel/features/offers/domain/entities/offer.dart';
import 'package:skardu_travel/features/offers/presentation/widgets/offer_widgets.dart';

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
    for (final r in [Routes.splash, Routes.shell, Routes.chat, Routes.planner, Routes.scanCheckIn, Routes.lostFound,
        Routes.onboarding, Routes.destination, Routes.smartPlanner, Routes.currency,
        Routes.flights, Routes.assistant, Routes.offlinePack]) {
      expect(names, contains(r));
    }
  });

  test('new marketplace and admin routes are registered', () {
    final names = AppPages.pages.map((p) => p.name).toSet();
    for (final r in [
      Routes.addPlace, Routes.myPlaces, Routes.offers, Routes.myOffers, Routes.offerForm, Routes.rentals,
      Routes.rentalDetail, Routes.vehicleForm, Routes.admin, Routes.adminApprovals, Routes.adminManage,
      Routes.adminUsers, Routes.adminPromo, Routes.adminBroadcast, Routes.adminAnalytics, Routes.adminContent,
      Routes.adminSos, Routes.adminDisputes, Routes.adminPayouts, Routes.adminBookings, Routes.roomCalendar,
      Routes.partnerReviews,
    ]) {
      expect(names, contains(r), reason: r);
    }
  });

  testWidgets('empty state shows icon, message and action', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_app(EmptyView(message: 'No hotels yet', icon: Icons.hotel_outlined, actionLabel: 'Add', onAction: () => taps++)));
    expect(find.byIcon(Icons.hotel_outlined), findsOneWidget);
    expect(find.text('No hotels yet'), findsOneWidget);
    await tester.tap(find.text('Add'));
    expect(taps, 1);
    await tester.pumpWidget(_app(const EmptyView(message: 'Nothing')));
    expect(find.byType(FilledButton), findsNothing);
  });

  testWidgets('tool grid has rent a car, offers and add place', (tester) async {
    await tester.pumpWidget(_app(const ToolGrid()));
    expect(find.text('Rent a car'), findsOneWidget);
    expect(find.text('Offers'), findsOneWidget);
    expect(find.text('Add place'), findsOneWidget);
  });

  testWidgets('offer badge shows the best discount', (tester) async {
    await tester.pumpWidget(_app(const OfferBadge(offers: [
      Offer(id: 1, title: 'a', discountPercent: 10),
      Offer(id: 2, title: 'b', discountPercent: 25),
    ])));
    expect(find.text('-25%'), findsOneWidget);
  });
}
