// Host room calendar, partner reviews inbox and the traveler's "Report a problem".
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/app/theme/app_theme.dart';
import 'package:skardu_travel/app/translations/app_translations.dart';
import 'package:skardu_travel/core/error/failures.dart';
import 'package:skardu_travel/core/utils/result.dart';
import 'package:skardu_travel/core/widgets/state_views.dart';
import 'package:skardu_travel/features/bookings/domain/entities/booking.dart';
import 'package:skardu_travel/features/bookings/domain/entities/problem_report.dart';
import 'package:skardu_travel/features/bookings/domain/repositories/bookings_repository.dart';
import 'package:skardu_travel/features/bookings/domain/usecases/booking_usecases.dart';
import 'package:skardu_travel/features/bookings/presentation/controllers/booking_detail_controller.dart';
import 'package:skardu_travel/features/bookings/presentation/widgets/problem_report_section.dart';
import 'package:skardu_travel/features/feedback/domain/entities/review.dart';
import 'package:skardu_travel/features/feedback/domain/repositories/feedback_repository.dart';
import 'package:skardu_travel/features/hotels/domain/entities/hotel.dart';
import 'package:skardu_travel/features/hotels/domain/entities/room_day.dart';
import 'package:skardu_travel/features/hotels/domain/repositories/hotels_repository.dart';
import 'package:skardu_travel/features/partner/presentation/controllers/partner_reviews_controller.dart';
import 'package:skardu_travel/features/partner/presentation/controllers/room_calendar_controller.dart';
import 'package:skardu_travel/features/partner/presentation/pages/partner_reviews_page.dart';
import 'package:skardu_travel/features/partner/presentation/pages/room_calendar_page.dart';

const _notUsed = Err<Never>(UnknownFailure('not used in this test'));

class FakeHotels implements HotelsRepository {
  final calls = <String>[];
  final blocks = <DateTime, int>{};

  @override
  Future<Result<List<RoomDay>>> roomCalendar(int roomId, DateTime start, int days) async {
    calls.add('cal ${start.toIso8601String().substring(0, 10)} $days');
    return Ok([
      for (var i = 0; i < days; i++)
        () {
          final d = DateTime(start.year, start.month, start.day + i);
          final booked = d.day == 20 ? 1 : 0;
          final blocked = blocks[d] ?? 0;
          return RoomDay(day: d, quantity: 2, booked: booked, blocked: blocked, available: 2 - booked - blocked);
        }(),
    ]);
  }

  @override
  Future<Result<void>> blockRoom(int roomId, List<DateTime> days, int count) async {
    calls.add('block ${days.map((d) => d.day).join(',')} x$count');
    for (final d in days) {
      if (count == 0) {
        blocks.remove(d);
      } else {
        blocks[d] = count;
      }
    }
    return const Ok(null);
  }

  @override
  Future<Result<List<Hotel>>> myHotels() async => const Ok([
        Hotel(id: 1, name: 'Lake View', lat: 0, lng: 0),
        Hotel(id: 2, name: 'Fort Inn', lat: 0, lng: 0),
      ]);

  @override
  dynamic noSuchMethod(Invocation invocation) => Future.value(_notUsed);
}

class FakeFeedback implements FeedbackRepository {
  final replies = <String>[];
  @override
  Future<Result<List<Review>>> reviews(String targetType, int targetId) async => Ok(targetId == 1
      ? const [
          Review(id: 11, rating: 5, comment: 'Great view', userName: 'Sara'),
          Review(id: 12, rating: 3, comment: 'Cold water', userName: 'Ali', reply: 'Fixed now'),
        ]
      : const []);

  @override
  Future<Result<void>> reply(int reviewId, String reply) async {
    replies.add('$reviewId:$reply');
    return const Ok(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => Future.value(_notUsed);
}

class FakeBookings implements BookingsRepository {
  final reports = <ProblemReport>[];
  @override
  Future<Result<ProblemReport>> reportProblem(int bookingId, String reason) async {
    final p = ProblemReport(id: reports.length + 1, bookingId: bookingId, reason: reason);
    reports.insert(0, p);
    return Ok(p);
  }

  @override
  Future<Result<List<ProblemReport>>> problemReports(int bookingId) async => Ok(List.of(reports));

  @override
  Future<Result<Booking>> get(int id) async => Ok(Booking(id: id, code: 'SKD9', type: 'hotel', status: 'completed', title: 'Stay'));

  @override
  Future<Result<Booking>> uploadPaymentProof(int id, File image) async => const Err(UnknownFailure('x'));

  @override
  dynamic noSuchMethod(Invocation invocation) => Future.value(_notUsed);
}

Widget _app(Widget home) => GetMaterialApp(
      theme: AppTheme.light(),
      translations: AppTranslations(),
      locale: AppTranslations.english,
      home: home,
    );

Future<void> _flushSnack(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 4));
  await tester.pumpAndSettle();
}

const _room = Room(id: 5, name: 'Deluxe', capacity: 2, quantity: 2, pricePerNight: 7000);

void main() {
  setUp(() => Get.testMode = true);
  tearDown(Get.reset);

  group('room calendar', () {
    test('RoomDay parses new and old server answers', () {
      final d = RoomDay.fromJson({'day': '2027-01-05', 'available': 1, 'booked': 1, 'blocked': 0, 'quantity': 2});
      expect(d.day, DateTime(2027, 1, 5));
      expect(d.hasBooking, isTrue);
      expect(d.isFull, isFalse);
      final old = RoomDay.fromJson({'day': '2027-01-05', 'available': 3});
      expect(old.quantity, 3);
      expect(old.blocked, 0);
    });

    test('controller loads the month, ignores past days, blocks and reopens', () async {
      final repo = FakeHotels();
      final c = Get.put(RoomCalendarController(repo, _room, clock: () => DateTime(2027, 3, 10, 15)));
      await Future<void>.delayed(Duration.zero);
      expect(c.month.value, DateTime(2027, 3));
      expect(repo.calls.first, 'cal 2027-03-01 31');
      expect(c.days[DateTime(2027, 3, 20)]!.booked, 1);
      expect(c.canGoBack, isFalse);

      c.toggle(DateTime(2027, 3, 9)); // yesterday
      expect(c.selected, isEmpty);
      c.toggle(DateTime(2027, 3, 15));
      c.toggle(DateTime(2027, 3, 12));
      c.toggle(DateTime(2027, 3, 13));
      c.toggle(DateTime(2027, 3, 13)); // tap again = unselect
      expect(await c.blockSelected(1), isTrue);
      expect(repo.calls, contains('block 12,15 x1'));
      expect(c.selected, isEmpty);
      expect(c.days[DateTime(2027, 3, 12)]!.blocked, 1);

      c.toggle(DateTime(2027, 3, 12));
      expect(await c.unblockSelected(), isTrue);
      expect(repo.calls, contains('block 12 x0'));
      expect(c.days[DateTime(2027, 3, 12)]!.blocked, 0);

      c.changeMonth(1);
      await Future<void>.delayed(Duration.zero);
      expect(c.month.value, DateTime(2027, 4));
      expect(repo.calls.last, 'cal 2027-04-01 30');
      for (var i = 0; i < 20; i++) {
        c.changeMonth(1);
      }
      expect(c.month.value, DateTime(2028, 3), reason: 'one year ahead at most');
      expect(RoomCalendarController.daysIn(DateTime(2028, 2)), 29);
    });

    testWidgets('page: tap days then Block', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final repo = FakeHotels();
      final now = DateTime.now();
      Get.put(RoomCalendarController(repo, const Room(id: 5, name: 'Single', capacity: 1, quantity: 1, pricePerNight: 3000)));
      await tester.pumpWidget(_app(const RoomCalendarPage()));
      await tester.pumpAndSettle();
      expect(find.byType(DayCell), findsNWidgets(RoomCalendarController.daysIn(now)));
      expect(find.byKey(const Key('block_selected')), findsNothing);
      // pick the last day of this month (never in the past)
      final last = RoomCalendarController.daysIn(now);
      await tester.tap(find.widgetWithText(DayCell, '$last'));
      await tester.pumpAndSettle();
      expect(find.text('1 day(s)'), findsOneWidget);
      await tester.tap(find.byKey(const Key('block_selected')));
      await tester.pumpAndSettle();
      expect(repo.calls.where((c) => c.startsWith('block')).single, 'block $last x1');
      await _flushSnack(tester);
    });
  });

  group('partner reviews', () {
    test('host sees reviews per hotel and replies', () async {
      final fb = FakeFeedback();
      final c = PartnerReviewsController(fb, role: 'host', userId: 3, hotels: FakeHotels());
      await c.loadTargets();
      expect(c.targets.map((t) => t.name), ['Lake View', 'Fort Inn']);
      expect(c.selected.value!.id, 1);
      expect(c.reviews.length, 2);
      expect(c.unanswered, 1);
      expect(await c.reply(c.reviews.first, '  '), isFalse);
      expect(await c.reply(c.reviews.first, 'Thank you!'), isTrue);
      expect(fb.replies, ['11:Thank you!']);
      expect(c.reviews.first.reply, 'Thank you!');
      expect(c.unanswered, 0);
      await c.select(c.targets.last);
      expect(c.reviews, isEmpty);
    });

    test('a driver is reviewed as themself', () async {
      final c = PartnerReviewsController(FakeFeedback(), role: 'driver', userId: 1);
      await c.loadTargets();
      expect(c.targets.single.type, 'driver');
      expect(c.targets.single.id, 1);
    });

    testWidgets('page: reply to a review', (tester) async {
      final fb = FakeFeedback();
      Get.put(PartnerReviewsController(fb, role: 'host', userId: 3, hotels: FakeHotels()));
      await tester.pumpWidget(_app(const PartnerReviewsPage()));
      await tester.pumpAndSettle();
      expect(find.text('Great view'), findsOneWidget);
      expect(find.text('↳ Fixed now'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Fort Inn'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Reply'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('reply_text')), 'See you again');
      await tester.tap(find.widgetWithText(FilledButton, 'Send'));
      await tester.pumpAndSettle();
      expect(fb.replies, ['11:See you again']);
      expect(find.text('↳ See you again'), findsOneWidget);
      await _flushSnack(tester);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Fort Inn'));
      await tester.pumpAndSettle();
      expect(find.text('No reviews yet'), findsOneWidget);
    });
  });

  group('report a problem', () {
    test('use case needs a real description', () async {
      final repo = FakeBookings();
      expect((await ReportProblem(repo)(const ProblemParams(1, 'bad'))).failureOrNull, isA<ValidationFailure>());
      expect(repo.reports, isEmpty);
      final ok = await ReportProblem(repo)(const ProblemParams(1, '  The heater did not work  '));
      expect(ok.dataOrNull!.reason, 'The heater did not work');
      expect(ProblemReport.fromJson({'id': 1, 'booking_id': 2, 'reason': 'x', 'status': 'refunded', 'resolution': 'done'}).isOpen, isFalse);
    });

    testWidgets('booking detail section: send a report, then see its status', (tester) async {
      final repo = FakeBookings();
      final c = BookingDetailController(GetBooking(repo), CancelBooking(repo), UploadPaymentProof(repo),
          report: ReportProblem(repo), reports: GetProblemReports(repo));
      c.booking.value = const Booking(id: 4, code: 'SKD9', type: 'hotel', status: 'completed', title: 'Stay');
      await tester.pumpWidget(_app(Scaffold(body: ProblemReportsSection(controller: c))));
      expect(find.text('Report a problem'), findsOneWidget);
      await tester.tap(find.text('Report a problem'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('problem_reason')), 'Room was not cleaned');
      await tester.tap(find.text('Send'));
      await tester.pumpAndSettle();
      expect(repo.reports.single.bookingId, 4);
      expect(find.text('Room was not cleaned'), findsOneWidget);
      expect(find.byType(StatusChip), findsOneWidget);
      expect(find.text('Report a problem'), findsNothing, reason: 'one open report at a time');
      await _flushSnack(tester);
    });
  });
}
