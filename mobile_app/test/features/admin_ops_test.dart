// Admin "Safety & money" screens and analytics charts, against an in-memory repository.
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/app/theme/app_theme.dart';
import 'package:skardu_travel/app/translations/app_translations.dart';
import 'package:skardu_travel/core/error/failures.dart';
import 'package:skardu_travel/core/usecase/usecase.dart';
import 'package:skardu_travel/core/utils/result.dart';
import 'package:skardu_travel/features/admin/domain/entities/admin_entities.dart';
import 'package:skardu_travel/features/admin/domain/repositories/admin_repository.dart';
import 'package:skardu_travel/features/admin/domain/usecases/admin_usecases.dart';
import 'package:skardu_travel/features/admin/presentation/controllers/admin_controllers.dart';
import 'package:skardu_travel/features/admin/presentation/pages/admin_ops_pages.dart';
import 'package:skardu_travel/features/admin/presentation/pages/admin_tools_pages.dart';
import 'package:skardu_travel/features/admin/presentation/widgets/admin_charts.dart';
import 'package:skardu_travel/features/bookings/domain/entities/booking.dart';

const _notUsed = Err<Never>(UnknownFailure('not used in this test'));

class OpsRepo implements AdminRepository {
  final handled = <int>[];
  final paid = <int>[];
  final resolved = <String>[];
  String? bookingFilter;

  var sos = <SosAlertInfo>[
    SosAlertInfo(id: 1, userId: 5, userName: 'Sara', lat: 35.3, lng: 75.6, phone: '0300', message: 'Stuck near Deosai', createdAt: DateTime(2026, 12, 1)),
    const SosAlertInfo(id: 2, userId: 6, userName: 'Ali', lat: 35.1, lng: 75.2, status: 'handled'),
  ];
  var disputeRows = <DisputeInfo>[
    const DisputeInfo(id: 9, bookingId: 3, raisedById: 5, reason: 'Room was cold', bookingCode: 'SKD123', raisedByName: 'Sara'),
  ];
  var payoutRows = <PayoutRow>[
    const PayoutRow(partnerId: 7, name: 'Hunza Host', bookings: 2, gross: 20000, commission: 2000, net: 18000, payoutAccount: 'JazzCash 0300'),
  ];

  @override
  Future<Result<List<SosAlertInfo>>> sosAlerts() async => Ok(sos);
  @override
  Future<Result<void>> markSosHandled(int id) async {
    handled.add(id);
    sos = [for (final a in sos) a.id == id ? SosAlertInfo(id: a.id, userId: a.userId, userName: a.userName, lat: a.lat, lng: a.lng, status: 'handled') : a];
    return const Ok(null);
  }

  @override
  Future<Result<List<DisputeInfo>>> disputes() async => Ok(disputeRows);
  @override
  Future<Result<DisputeInfo>> resolveDispute(int id, {required bool refund, required String resolution}) async {
    resolved.add('$id/$refund/$resolution');
    final d = DisputeInfo(id: id, bookingId: 3, raisedById: 5, reason: 'Room was cold', status: refund ? 'refunded' : 'resolved', resolution: resolution);
    disputeRows = [d];
    return Ok(d);
  }

  @override
  Future<Result<List<PayoutRow>>> payouts() async => Ok(payoutRows);
  @override
  Future<Result<double>> markPayoutPaid(int partnerId, {String? note}) async {
    paid.add(partnerId);
    payoutRows = [];
    return const Ok(18000);
  }

  @override
  Future<Result<List<Booking>>> bookings({String? status}) async {
    bookingFilter = status;
    const all = [
      Booking(id: 1, code: 'SKD1', type: 'hotel', status: 'completed', title: 'Shangrila', amount: 9000),
      Booking(id: 2, code: 'SKD2', type: 'tour', status: 'pending', title: 'Deosai jeep tour', amount: 5000),
    ];
    return Ok(status == null ? all : all.where((b) => b.status == status).toList());
  }

  @override
  Future<Result<AdminAnalytics>> analytics() async => Ok(AdminAnalytics.fromJson({
        'by_month': [
          {'month': '2026-11', 'bookings': 4, 'gross': 40000},
          {'month': '2026-12', 'bookings': 6, 'gross': 75000},
        ],
        'by_day': [
          for (var i = 1; i <= 30; i++) {'day': '2026-12-${i.toString().padLeft(2, '0')}', 'bookings': i % 3, 'gross': 1000.0 * (i % 3)},
        ],
        'by_type': {'hotel': 6, 'tour': 3, 'ride': 1},
        'top_cities': [
          ['Skardu', 5],
        ],
      }));

  @override
  Future<Result<AdminDashboard>> dashboard() async => const Ok(AdminDashboard());

  @override
  dynamic noSuchMethod(Invocation invocation) => Future.value(_notUsed);
}

Widget _app(Widget home) => GetMaterialApp(
      theme: AppTheme.light(),
      translations: AppTranslations(),
      locale: AppTranslations.english,
      home: home,
    );

/// Lets the 3 s feedback snackbar finish so no timer is left pending.
/// A 360 x 800 phone, so overflows show up.
void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Future<void> _flushSnack(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 4));
  await tester.pumpAndSettle();
}

void main() {
  late OpsRepo repo;
  setUp(() {
    Get.testMode = true;
    repo = OpsRepo();
    Get.put(AdminOpsController(repo));
  });
  tearDown(Get.reset);

  test('entities parse the new admin fields', () {
    final d = DisputeInfo.fromJson({'id': 1, 'booking_id': 2, 'raised_by_id': 3, 'reason': 'x', 'booking_code': 'AB', 'raised_by_name': 'Sara', 'booking_amount': 1200});
    expect(d.bookingCode, 'AB');
    expect(d.raisedByName, 'Sara');
    expect(d.bookingAmount, 1200);
    final a = AdminAnalytics.fromJson({
      'by_day': [
        {'day': '2026-12-01', 'bookings': 2, 'gross': 10},
      ],
      'by_type': {'hotel': 2, 'tour': 1},
      'by_month': [
        {'month': '2026-12', 'bookings': 3, 'gross': 30},
      ],
    });
    expect(a.byDay.single.bookings, 2);
    expect(a.totalBookings, 3);
    expect(a.totalGross, 30);
  });

  test('chart helpers', () {
    expect(compactPkr(950), '950');
    expect(compactPkr(12500), '13k');
    expect(compactPkr(1500), '1.5k');
    expect(compactPkr(2500000), '2.5M');
    expect(niceInterval(0), 1);
    expect(niceInterval(9), 5); // 9/4 = 2.25 -> 5
    expect(niceInterval(400), 100);
    expect(sosMapUri(35.3, 75.6).toString(), contains('query=35.300000,75.600000'));
  });

  test('ops controller: totals, mark handled, resolve, mark paid, filter', () async {
    final c = Get.find<AdminOpsController>();
    await c.loadAll();
    expect(c.openSos, 1);
    expect(c.openDisputes, 1);
    expect(c.totalOwed, 18000);
    await c.markHandled(c.sos.first);
    expect(repo.handled, [1]);
    expect(c.openSos, 0);
    expect(await c.resolve(c.disputes.first, refund: true, resolution: 'Refunded'), isTrue);
    expect(repo.resolved, ['9/true/Refunded']);
    expect(c.disputes.first.status, 'refunded');
    expect(await c.markPaid(c.payouts.first), isTrue);
    expect(repo.paid, [7]);
    expect(c.payouts, isEmpty);
    c.filterBookings('pending');
    await Future<void>.delayed(Duration.zero);
    expect(repo.bookingFilter, 'pending');
    expect(c.bookings.single.code, 'SKD2');
  });

  testWidgets('SOS page lists alerts with map link and mark handled', (tester) async {
    _phone(tester);
    await tester.pumpWidget(_app(const AdminSosPage()));
    await tester.pumpAndSettle();
    expect(find.text('Sara'), findsOneWidget);
    expect(find.text('Stuck near Deosai'), findsOneWidget);
    expect(find.text('Open map'), findsNWidgets(2));
    expect(find.text('Mark handled'), findsOneWidget, reason: 'only open alerts can be handled');
    await tester.tap(find.text('Mark handled'));
    await tester.pumpAndSettle();
    expect(repo.handled, [1]);
    expect(find.text('Mark handled'), findsNothing);
    await _flushSnack(tester);
  });

  testWidgets('disputes page resolves with a note', (tester) async {
    _phone(tester);
    await tester.pumpWidget(_app(const AdminDisputesPage()));
    await tester.pumpAndSettle();
    expect(find.text('Booking SKD123'), findsOneWidget);
    await tester.tap(find.text('Resolve'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Heater fixed');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(repo.resolved, ['9/false/Heater fixed']);
    expect(find.textContaining('Heater fixed'), findsOneWidget);
    await _flushSnack(tester);
  });

  testWidgets('payouts page shows the total and marks a partner paid', (tester) async {
    _phone(tester);
    await tester.pumpWidget(_app(const AdminPayoutsPage()));
    await tester.pumpAndSettle();
    expect(find.text('Hunza Host'), findsOneWidget);
    expect(find.text('Rs 18,000'), findsNWidgets(2)); // total + row
    await tester.tap(find.widgetWithText(FilledButton, 'Mark paid'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Mark paid').last);
    await tester.pumpAndSettle();
    expect(repo.paid, [7]);
    expect(find.text('Nothing owed to partners'), findsOneWidget);
    await _flushSnack(tester);
  });

  testWidgets('all bookings page filters by status', (tester) async {
    _phone(tester);
    await tester.pumpWidget(_app(const AdminBookingsPage()));
    await tester.pumpAndSettle();
    expect(find.text('Shangrila'), findsOneWidget);
    expect(find.text('Deosai jeep tour'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'pending'));
    await tester.pumpAndSettle();
    expect(repo.bookingFilter, 'pending');
    expect(find.text('Shangrila'), findsNothing);
    expect(find.text('Deosai jeep tour'), findsOneWidget);
  });

  testWidgets('analytics page draws bar, line and pie charts', (tester) async {
    _phone(tester);
    Get.put(AdminDashboardController(GetAdminDashboard(repo), repo));
    await tester.pumpWidget(_app(const AdminAnalyticsPage()));
    await tester.pumpAndSettle();
    expect(find.byType(BarChart), findsOneWidget);
    expect(find.byType(LineChart), findsOneWidget);
    await tester.scrollUntilVisible(find.byType(PieChart), 200);
    expect(find.byType(PieChart), findsOneWidget);
    expect(find.text('hotel (6)'), findsOneWidget);
    expect(const NoParams(), isNotNull);
  });
}
