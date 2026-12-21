import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';
import 'package:skardu_travel/core/error/failures.dart';
import 'package:skardu_travel/core/utils/result.dart';
import 'package:skardu_travel/features/admin/domain/entities/admin_entities.dart';
import 'package:skardu_travel/features/admin/domain/repositories/admin_repository.dart';
import 'package:skardu_travel/features/admin/domain/usecases/admin_usecases.dart';
import 'package:skardu_travel/features/my_places/domain/entities/new_place.dart';
import 'package:skardu_travel/features/my_places/domain/repositories/my_places_repository.dart';
import 'package:skardu_travel/features/my_places/domain/usecases/my_places_usecases.dart';
import 'package:skardu_travel/features/my_places/presentation/controllers/add_place_controller.dart';
import 'package:skardu_travel/features/offers/domain/entities/offer.dart';
import 'package:skardu_travel/features/offers/domain/repositories/offers_repository.dart';
import 'package:skardu_travel/features/offers/domain/usecases/offer_usecases.dart';
import 'package:skardu_travel/features/offers/presentation/controllers/my_offers_controller.dart';
import 'package:skardu_travel/features/places/domain/entities/place.dart';
import 'package:skardu_travel/features/rentals/domain/entities/rental.dart';
import 'package:skardu_travel/features/rentals/domain/entities/rental_filter.dart';
import 'package:skardu_travel/features/rentals/domain/repositories/rentals_repository.dart';
import 'package:skardu_travel/features/rentals/domain/usecases/rental_usecases.dart';
import 'package:skardu_travel/features/rentals/presentation/controllers/rentals_controller.dart';

const _notUsed = Err<Never>(UnknownFailure('not used in this test'));

/// Returns every car, ignoring the filter, like a lenient server would.
class FakeRentalsRepository implements RentalsRepository {
  final queries = <Map<String, dynamic>>[];
  final cars = const [
    RentalCar(id: 1, type: 'car', makeModel: 'Corolla', seats: 4, rentPerDay: 7000, city: 'Skardu', selfDrive: true, withDriver: false),
    RentalCar(id: 2, type: 'jeep', makeModel: 'Land Cruiser', seats: 7, rentPerDay: 15000, city: 'Skardu'),
    RentalCar(id: 3, type: 'jeep', makeModel: 'Prado', seats: 7, rentPerDay: 12000, city: 'Gilgit'),
    RentalCar(id: 4, type: 'coaster', makeModel: 'Coaster', seats: 22, rentPerDay: 25000, city: 'Skardu'),
  ];

  @override
  Future<Result<List<RentalCar>>> rentals(RentalFilter filter) async {
    queries.add(filter.toQuery());
    return Ok(List.of(cars));
  }

  @override
  Future<Result<RentalCar>> rental(int id, {DateTime? start, DateTime? end}) async => Ok(cars.firstWhere((c) => c.id == id));
}

class FakeMyPlacesRepository implements MyPlacesRepository {
  final submitted = <NewPlace>[];
  final updated = <int, NewPlace>{};

  @override
  Future<Result<Place>> submit(NewPlace place) async {
    submitted.add(place);
    return Ok(Place(id: 10, name: place.name, category: place.category, lat: place.lat!, lng: place.lng!, approval: 'pending'));
  }

  @override
  Future<Result<Place>> update(int id, NewPlace place) async {
    updated[id] = place;
    return Ok(Place(id: id, name: place.name, category: place.category, lat: place.lat!, lng: place.lng!, approval: 'pending'));
  }

  @override
  Future<Result<String>> uploadPhoto(File file) async => const Ok('/uploads/x.jpg');

  @override
  dynamic noSuchMethod(Invocation invocation) => Future.value(_notUsed);
}

class FakeOffersRepository implements OffersRepository {
  final created = <OfferInput>[];
  final store = <Offer>[const Offer(id: 1, title: 'Old deal', targetType: 'hotel', targetId: 1, discountPercent: 10)];

  @override
  Future<Result<List<Offer>>> mine() async => Ok(List.of(store));

  @override
  Future<Result<Offer>> create(OfferInput input) async {
    created.add(input);
    final o = Offer(id: store.length + 1, title: input.title, targetType: input.targetType, targetId: input.targetId);
    store.add(o);
    return Ok(o);
  }

  @override
  Future<Result<void>> delete(int id) async {
    store.removeWhere((o) => o.id == id);
    return const Ok(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => Future.value(_notUsed);
}

class FakeAdminRepository implements AdminRepository {
  final decisions = <String>[];
  final broadcasts = <String>[];

  @override
  Future<Result<void>> decide(String kind, int id, String status) async {
    decisions.add('$kind/$id/$status');
    return const Ok(null);
  }

  @override
  Future<Result<int>> broadcast({required String title, required String body, String? role}) async {
    broadcasts.add('$title|${role ?? 'all'}');
    return const Ok(42);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => Future.value(_notUsed);
}

void main() {
  setUp(() => Get.testMode = true);
  tearDown(Get.reset);

  group('Rentals', () {
    test('GetRentals re-applies the filter locally and sorts', () async {
      final repo = FakeRentalsRepository();
      final r = await GetRentals(repo)(const RentalFilter(city: 'Skardu', type: 'jeep'));
      expect(r.dataOrNull!.map((c) => c.id), [2]);
      final cheap = await GetRentals(repo)(const RentalFilter(maxPrice: 13000));
      expect(cheap.dataOrNull!.map((c) => c.id), [1, 3]);
      final seats = await GetRentals(repo)(const RentalFilter(seats: 7, sort: 'seats'));
      expect(seats.dataOrNull!.map((c) => c.id), [4, 2, 3]);
    });

    test('GetRentals rejects an end date before the start date without calling the server', () async {
      final repo = FakeRentalsRepository();
      final r = await GetRentals(repo)(RentalFilter(startDate: DateTime(2027, 5, 3), endDate: DateTime(2027, 5, 1)));
      expect(r.failureOrNull, isA<ValidationFailure>());
      expect(repo.queries, isEmpty);
    });

    test('RentalsController loads on init and applies the driver filter', () async {
      final repo = FakeRentalsRepository();
      final c = Get.put(RentalsController(GetRentals(repo)));
      await c.load();
      expect(c.cars.length, 4);
      expect(c.cars.first.id, 1); // cheapest first
      c.setDrive('self');
      await c.load();
      expect(c.driveMode, 'self');
      expect(c.cars.map((x) => x.id), [1]);
      expect(repo.queries.last['self_drive'], true);
      c.setDrive(null);
      await c.load();
      expect(c.driveMode, isNull);
      expect(c.cars.length, 4);
    });
  });

  group('Add place', () {
    AddPlaceController build(FakeMyPlacesRepository repo, {Place? editing}) =>
        Get.put(AddPlaceController(SubmitPlace(repo), repo, editing: editing));

    test('validates name, pin and entry fee before sending', () async {
      final repo = FakeMyPlacesRepository();
      final c = build(repo);
      c.name = ' ';
      expect(await c.save(), isNull);
      expect(c.error.value, contains('name'));

      c.name = 'Kachura Lake';
      expect(await c.save(), isNull);
      expect(c.error.value, contains('pin'));

      c.pin.value = const LatLng(35.43, 75.45);
      c.entryFee = 'abc';
      expect(await c.save(), isNull);
      expect(c.error.value, contains('number'));
      expect(repo.submitted, isEmpty);

      c.entryFee = '200';
      c.category.value = 'lake';
      c.photos.add('/uploads/k.jpg');
      final p = await c.save();
      expect(p, isNotNull);
      expect(p!.isPending, isTrue);
      expect(c.error.value, isNull);
      final sent = repo.submitted.single;
      expect(sent.entryFee, 200);
      expect(sent.category, 'lake');
      expect(sent.toJson()['photos'], ['/uploads/k.jpg']);
    });

    test('editing prefills the form and sends a PATCH for that id', () async {
      final repo = FakeMyPlacesRepository();
      const place = Place(id: 7, name: 'Old Fort', category: 'fort', lat: 35.2, lng: 75.6, entryFee: 50, photos: ['/a.jpg'], openingHours: '9-5');
      final c = build(repo, editing: place);
      expect(c.isEdit, isTrue);
      expect(c.name, 'Old Fort');
      expect(c.entryFee, '50');
      expect(c.pin.value, const LatLng(35.2, 75.6));
      c.name = 'Kharpocho Fort';
      final p = await c.save();
      expect(p?.id, 7);
      expect(repo.updated[7]!.name, 'Kharpocho Fort');
      expect(repo.submitted, isEmpty);
    });
  });

  group('Offers & admin', () {
    test('MyOffersController: partners cannot post general offers; valid offers are created', () async {
      final repo = FakeOffersRepository();
      final c = Get.put(MyOffersController(GetMyOffers(repo), SaveOffer(repo), DeleteOffer(repo),
          (type) async => [OfferTarget(type, 1, 'My hotel')]));
      await c.load();
      expect(c.offers.length, 1);
      expect(c.targetTypes, isNot(contains('general')));

      final problem = await c.save(const OfferInput(targetType: 'general', title: 'Eid', discountPercent: 10));
      expect(problem, isNotNull);
      expect(repo.created, isEmpty);

      await c.loadTargets('hotel');
      expect(c.targets.single.name, 'My hotel');
      final ok = await c.save(const OfferInput(targetType: 'hotel', targetId: 1, title: 'Winter 20%', discountPercent: 20));
      expect(ok, isNull);
      expect(repo.created.single.title, 'Winter 20%');
      await c.load();
      expect(c.offers.length, 2);

      await c.delete(c.offers.first);
      expect(c.offers.length, 1);
    });

    test('admin use cases validate before calling the API', () async {
      final repo = FakeAdminRepository();
      expect((await DecidePending(repo)(const DecisionParams('spaceships', 1, approve: true))).failureOrNull, isA<ValidationFailure>());
      await DecidePending(repo)(const DecisionParams('places', 5, approve: false));
      expect(repo.decisions, ['places/5/rejected']);
      expect((await SendBroadcast(repo)(const BroadcastParams(' ', 'x'))).failureOrNull, isA<ValidationFailure>());
      final sent = await SendBroadcast(repo)(const BroadcastParams('Babusar closed', 'Snow', role: 'driver'));
      expect(sent.dataOrNull, 42);
      expect(repo.broadcasts, ['Babusar closed|driver']);
      expect(AdminKinds.approvals, contains('places'));
    });
  });
}
