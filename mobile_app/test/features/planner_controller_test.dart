import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/features/planner/domain/usecases/planner_usecases.dart';
import 'package:skardu_travel/features/planner/presentation/controllers/planner_controller.dart';

import '../fakes.dart';

void main() {
  setUp(() => Get.testMode = true);
  tearDown(Get.reset);

  PlannerController build(FakePlannerRepository repo) =>
      Get.put(PlannerController(GetPlannedTrips(repo), CreatePlannedTrip(repo), repo));

  test('loads trips on init', () async {
    final c = build(FakePlannerRepository());
    await c.load();
    expect(c.loading.value, isFalse);
    expect(c.trips.map((t) => t.title), ['Skardu weekend']);
    expect(c.error.value, isNull);
  });

  test('shows the failure message when loading fails', () async {
    final c = build(FakePlannerRepository(fail: true));
    await c.load();
    expect(c.trips, isEmpty);
    expect(c.error.value, isNotNull);
  });

  test('create validates the title and adds the trip', () async {
    final repo = FakePlannerRepository();
    final c = build(repo);
    await c.load();
    expect(await c.create(const NewTripParams(title: '  ')), isNull);
    final t = await c.create(NewTripParams(title: 'Hunza', start: DateTime(2026, 8, 1), end: DateTime(2026, 8, 5), people: 3));
    expect(t?.title, 'Hunza');
    expect(c.trips.length, 2);
  });

  test('create rejects an end date before the start date', () async {
    final c = build(FakePlannerRepository());
    final t = await c.create(NewTripParams(title: 'Oops', start: DateTime(2026, 8, 5), end: DateTime(2026, 8, 1)));
    expect(t, isNull);
  });

  test('delete removes the trip', () async {
    final c = build(FakePlannerRepository());
    await c.load();
    await c.delete(c.trips.first);
    expect(c.trips, isEmpty);
  });
}
