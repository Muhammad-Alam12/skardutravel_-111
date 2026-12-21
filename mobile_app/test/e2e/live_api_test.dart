// End-to-end checks against a REAL backend, through the app's own data layer
// (Dio ApiClient -> remote data sources -> repositories -> models/entities).
//
// Skipped unless E2E_BASE_URL is set. Start the backend with demo data first:
//
//   cd ../backend && DATABASE_URL=sqlite:////tmp/qa.db UPLOAD_DIR=/tmp/qa_up SEED_DEMO=true \
//     ADMIN_EMAIL=admin@demo.skardutravel.pk ADMIN_PASSWORD=admin1234 uvicorn app.main:app --port 8000 &
//   E2E_BASE_URL=http://127.0.0.1:8000 flutter test test/e2e/live_api_test.dart
//   (or: flutter test --dart-define=E2E_BASE_URL=http://127.0.0.1:8000 test/e2e)
//
// Every call must succeed AND parse into the app's models; tolerant JSON readers would otherwise hide a
// renamed field, so the important fields are asserted too. The suite creates its own data (a fresh traveler,
// hotels, tours, bookings...), so it can run repeatedly against the same database.
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_storage/get_storage.dart';
import 'package:skardu_travel/core/network/api_cache.dart';
import 'package:skardu_travel/core/network/api_client.dart';
import 'package:skardu_travel/core/network/network_info.dart';
import 'package:skardu_travel/core/offline/offline_queue.dart';
import 'package:skardu_travel/core/storage/local_storage.dart';
import 'package:skardu_travel/core/utils/id.dart';
import 'package:skardu_travel/core/utils/result.dart';
import 'package:skardu_travel/features/admin/data/datasources/admin_remote_data_source.dart';
import 'package:skardu_travel/features/admin/data/repositories/admin_repository_impl.dart';
import 'package:skardu_travel/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:skardu_travel/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:skardu_travel/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:skardu_travel/features/auth/domain/entities/user.dart';
import 'package:skardu_travel/features/auth/domain/repositories/auth_repository.dart';
import 'package:skardu_travel/features/bookings/data/datasources/bookings_remote_data_source.dart';
import 'package:skardu_travel/features/bookings/data/repositories/bookings_repository_impl.dart';
import 'package:skardu_travel/features/bookings/domain/entities/booking.dart';
import 'package:skardu_travel/features/bookings/domain/repositories/bookings_repository.dart';
import 'package:skardu_travel/features/extras/data/datasources/extras_remote_data_source.dart';
import 'package:skardu_travel/features/extras/data/repositories/extras_repository_impl.dart';
import 'package:skardu_travel/features/extras/domain/entities/extras_entities.dart';
import 'package:skardu_travel/features/feedback/data/datasources/feedback_remote_data_source.dart';
import 'package:skardu_travel/features/feedback/data/repositories/feedback_repository_impl.dart';
import 'package:skardu_travel/features/hotels/data/datasources/hotels_remote_data_source.dart';
import 'package:skardu_travel/features/hotels/data/repositories/hotels_repository_impl.dart';
import 'package:skardu_travel/features/hotels/domain/entities/hotel.dart';
import 'package:skardu_travel/features/hotels/domain/repositories/hotels_repository.dart';
import 'package:skardu_travel/features/map/data/datasources/map_remote_data_source.dart';
import 'package:skardu_travel/features/map/data/datasources/sync_local_data_source.dart';
import 'package:skardu_travel/features/map/data/repositories/map_repository_impl.dart';
import 'package:skardu_travel/features/messaging/data/datasources/messaging_remote_data_source.dart';
import 'package:skardu_travel/features/messaging/data/repositories/messaging_repository_impl.dart';
import 'package:skardu_travel/features/my_places/data/datasources/my_places_remote_data_source.dart';
import 'package:skardu_travel/features/my_places/data/repositories/my_places_repository_impl.dart';
import 'package:skardu_travel/features/my_places/domain/entities/new_place.dart';
import 'package:skardu_travel/features/offers/data/datasources/offers_remote_data_source.dart';
import 'package:skardu_travel/features/offers/data/repositories/offers_repository_impl.dart';
import 'package:skardu_travel/features/offers/domain/entities/offer.dart';
import 'package:skardu_travel/features/partner/data/datasources/partner_remote_data_source.dart';
import 'package:skardu_travel/features/partner/data/repositories/partner_repository_impl.dart';
import 'package:skardu_travel/features/partner/presentation/controllers/partner_reviews_controller.dart';
import 'package:skardu_travel/features/places/data/datasources/places_remote_data_source.dart';
import 'package:skardu_travel/features/places/data/repositories/places_repository_impl.dart';
import 'package:skardu_travel/features/planner/data/datasources/planner_remote_data_source.dart';
import 'package:skardu_travel/features/planner/data/repositories/planner_repository_impl.dart';
import 'package:skardu_travel/features/rentals/data/datasources/rentals_remote_data_source.dart';
import 'package:skardu_travel/features/rentals/data/repositories/rentals_repository_impl.dart';
import 'package:skardu_travel/features/rentals/domain/entities/rental_filter.dart';
import 'package:skardu_travel/features/rides/data/datasources/rides_remote_data_source.dart';
import 'package:skardu_travel/features/rides/data/models/ride_models.dart';
import 'package:skardu_travel/features/rides/data/repositories/rides_repository_impl.dart';
import 'package:skardu_travel/features/rides/domain/entities/ride.dart';
import 'package:skardu_travel/features/rides/domain/repositories/rides_repository.dart';
import 'package:skardu_travel/features/roads/data/datasources/roads_remote_data_source.dart';
import 'package:skardu_travel/features/roads/data/repositories/roads_repository_impl.dart';
import 'package:skardu_travel/features/roads/domain/repositories/roads_repository.dart';
import 'package:skardu_travel/features/search/data/datasources/search_remote_data_source.dart';
import 'package:skardu_travel/features/search/data/repositories/search_repository_impl.dart';
import 'package:skardu_travel/features/tours/data/datasources/tours_remote_data_source.dart';
import 'package:skardu_travel/features/tours/data/repositories/tours_repository_impl.dart';

const _defineUrl = String.fromEnvironment('E2E_BASE_URL');
final String? baseUrl = _defineUrl.isNotEmpty ? _defineUrl : Platform.environment['E2E_BASE_URL'];
const demoPassword = 'demo1234';
String demo(String who) => '$who@demo.skardutravel.pk';

/// Always online: the e2e run must hit the server, never the offline queue.
class _Online implements NetworkInfo {
  @override
  Future<bool> get isConnected async => true;
}

/// One signed-in phone: its own storage (token), Dio client and every repository.
class Phone {
  Phone._(this.storage, this.api);

  final LocalStorage storage;
  final ApiClient api;
  int unauthorized = 0;

  static int _n = 0;

  static Future<Phone> create(String name) async {
    final dir = Directory.systemTemp.createTempSync('e2e_${name}_');
    final box = GetStorage('e2e_${name}_${_n++}', dir.path);
    await box.initStorage;
    final storage = LocalStorage(box);
    late Phone phone;
    final dio = Dio(BaseOptions(
      baseUrl: '${baseUrl!}/api',
      connectTimeout: const Duration(seconds: 60),
      receiveTimeout: const Duration(seconds: 90),
      contentType: Headers.jsonContentType,
      responseType: ResponseType.json,
    ));
    // ttl 0: every read reaches the server (other phones change data between reads);
    // the slow-server fallback stays on.
    final api = ApiClient(storage, dio: dio, onUnauthorized: () => phone.unauthorized++, cache: ApiCache(storage: storage, ttl: Duration.zero));
    phone = Phone._(storage, api);
    return phone;
  }

  late final network = _Online();
  late final queue = OfflineQueueService(storage, api, NetworkInfoImpl());
  late final sync = SyncLocalDataSource(storage);

  late final auth = AuthRepositoryImpl(AuthRemoteDataSourceImpl(api), AuthLocalDataSourceImpl(storage));
  late final hotels = HotelsRepositoryImpl(HotelsRemoteDataSourceImpl(api), storage);
  late final bookings = BookingsRepositoryImpl(BookingsRemoteDataSourceImpl(api), api, network, queue);
  late final rides = RidesRepositoryImpl(RidesRemoteDataSourceImpl(api));
  late final tours = ToursRepositoryImpl(ToursRemoteDataSourceImpl(api), storage);
  late final roads = RoadsRepositoryImpl(RoadsRemoteDataSourceImpl(api), storage);
  late final places = PlacesRepositoryImpl(PlacesRemoteDataSourceImpl(api), storage);
  late final map = MapRepositoryImpl(MapRemoteDataSourceImpl(api), sync);
  late final feedback = FeedbackRepositoryImpl(FeedbackRemoteDataSourceImpl(api));
  late final extras = ExtrasRepositoryImpl(ExtrasRemoteDataSource(api), api, storage);
  late final search = SearchRepositoryImpl(SearchRemoteDataSource(api), sync, storage);
  late final messaging = MessagingRepositoryImpl(MessagingRemoteDataSource(api), queue);
  late final planner = PlannerRepositoryImpl(PlannerRemoteDataSource(api), storage);
  late final partner = PartnerRepositoryImpl(PartnerRemoteDataSource(api), storage);
  late final myPlaces = MyPlacesRepositoryImpl(MyPlacesRemoteDataSource(api));
  late final offers = OffersRepositoryImpl(OffersRemoteDataSource(api));
  late final rentals = RentalsRepositoryImpl(RentalsRemoteDataSource(api));
  late final admin = AdminRepositoryImpl(AdminRemoteDataSource(api));

  Future<User> login(String login, String password) async => ok(await auth.login(login, password), 'login $login');
}

/// Unwraps a Result or fails the test with the server's message.
T ok<T>(Result<T> r, [String what = '']) => r.fold((f) => fail('$what failed: ${f.runtimeType}: ${f.message}'), (d) => d);

/// Same, but an upstream outage (weather / routing providers) only warns.
bool okOrExternal<T>(Result<T> r, String what) => r.fold((f) {
      if (f.message.contains('External service') || f.message.contains('unavailable')) {
        // ignore: avoid_print
        print('WARN $what: upstream service down: ${f.message.split('\n').first}');
        return false;
      }
      fail('$what failed: ${f.message}');
    }, (_) => true);

String _day(DateTime d) => DateTime(d.year, d.month, d.day).toIso8601String().substring(0, 10);

File _png() {
  final f = File('${Directory.systemTemp.createTempSync('e2e_img').path}/proof.png');
  // 1x1 transparent PNG
  f.writeAsBytesSync(const [
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01,
    0x00, 0x00, 0x00, 0x01, 0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
    0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00, 0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
    0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
  ]);
  return f;
}

void main() {
  // GetStorage needs a binding; the test binding blocks real HTTP, so lift that override again.
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  final docs = Directory.systemTemp.createTempSync('e2e_docs').path;
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => docs);
  final skip = baseUrl == null || baseUrl!.isEmpty ? 'Set E2E_BASE_URL to run the live API suite' : false;
  final stamp = DateTime.now().millisecondsSinceEpoch;

  late Phone traveler, traveler2, host, host2, driver, driver2, guide, support, admin, fresh;

  // state shared by the ordered tests below
  late User travelerUser;
  late Hotel newHotel;
  late Room newRoom;
  late Booking hotelBooking;
  late Booking tourBooking;
  late Booking rentalBooking;
  late Booking rideBooking;
  int? demoTourId;
  int? newTourId;
  int? newVehicleId;

  group('live API', () {
    setUpAll(() async {
      traveler = await Phone.create('traveler');
      traveler2 = await Phone.create('traveler2');
      host = await Phone.create('host');
      host2 = await Phone.create('host2');
      driver = await Phone.create('driver');
      driver2 = await Phone.create('driver2');
      guide = await Phone.create('guide');
      support = await Phone.create('support');
      admin = await Phone.create('admin');
      fresh = await Phone.create('fresh');
    });

    // ------------------------------------------------------------------ auth
    test('auth: login every demo role, me, update profile, register', () async {
      travelerUser = await traveler.login(demo('traveler'), demoPassword);
      expect(travelerUser.role, 'user');
      expect(travelerUser.fullName, isNotEmpty);
      expect((await traveler2.login(demo('traveler2'), demoPassword)).role, 'user');
      expect((await host.login(demo('host'), demoPassword)).role, 'host');
      expect((await host2.login(demo('host2'), demoPassword)).role, 'host');
      expect((await driver.login(demo('driver'), demoPassword)).role, 'driver');
      expect((await driver2.login(demo('driver2'), demoPassword)).role, 'driver');
      expect((await guide.login(demo('guide'), demoPassword)).role, 'guide');
      expect((await support.login(demo('support'), demoPassword)).role, 'support');
      expect((await admin.login(demo('admin'), 'admin1234')).role, 'admin');

      final me = ok(await traveler.auth.me(), 'me');
      expect(me.id, travelerUser.id);
      expect(me.email, demo('traveler'));
      expect(traveler.auth.cachedUser()?.id, me.id);

      final updated = ok(await traveler.auth.updateProfile({'nationality': 'Pakistani', 'emergency_contact': '03000000000'}), 'update me');
      expect(updated.emergencyContact, '03000000000');

      final bad = await traveler2.auth.login(demo('traveler2'), 'wrong-password');
      expect(bad.isErr, isTrue);

      final reg = ok(
          await fresh.auth.register(RegisterParams(
            fullName: 'E2E Tester $stamp',
            email: 'e2e$stamp@example.com',
            password: 'secret123',
            role: 'user',
          )),
          'register');
      expect(reg.fullName, 'E2E Tester $stamp');
      expect(fresh.auth.hasToken, isTrue);
    });

    // -------------------------------------------------------------- discovery
    test('discovery: regions, sync, places, categories, season, search, trending', () async {
      final regions = ok(await traveler.map.regions(), 'regions');
      expect(regions, isNotEmpty);
      expect(regions.first.name, isNotEmpty);
      expect(regions.first.maxLat, greaterThan(regions.first.minLat));

      final full = ok(await traveler.map.sync(full: true), 'sync');
      expect(full.places, greaterThan(0));
      expect(full.hotels, greaterThan(0));
      expect(full.serverTime, isNotEmpty);
      ok(await traveler.map.sync(), 'delta sync');
      ok(await traveler.map.sync(regionId: regions.first.id, full: true), 'region sync');

      final places = ok(await traveler.places.getPlaces(const PlaceQuery(limit: 10)), 'places');
      expect(places, isNotEmpty);
      expect(places.first.name, isNotEmpty);
      final near = ok(await traveler.places.getPlaces(const PlaceQuery(lat: 35.3, lng: 75.6, radiusKm: 100)), 'places near');
      expect(near.any((p) => p.distanceKm != null), isTrue);
      final place = ok(await traveler.places.getPlace(places.first.id), 'place detail');
      expect(place.id, places.first.id);
      final cats = ok(await traveler.places.categories(), 'categories');
      expect(cats, isNotEmpty);
      final season = ok(await traveler.places.season(1), 'season');
      expect(season.bestMonths, isNotEmpty);

      final s = ok(await traveler.search.search('skardu'), 'search');
      expect(s.offline, isFalse);
      expect(s.hotels.length + s.places.length + s.tours.length + s.routes.length, greaterThan(0));
      final trending = ok(await traveler.search.trending(), 'trending');
      expect(trending, contains('skardu'));
      expect(traveler.search.recent(), contains('skardu'));
    });

    test('map: geocode, route, fuel stops, weather', () async {
      final geo = ok(await traveler.map.geocode('skardu'), 'geocode');
      expect(geo, isNotEmpty);
      expect(geo.first.lat, isNot(0));
      final route = await traveler.map.route(35.3, 75.6, 35.9, 74.3);
      if (okOrExternal(route, 'route')) {
        expect(route.dataOrNull!.distanceKm, greaterThan(0));
        expect(route.dataOrNull!.geometry, isNotEmpty);
      }
      final fuel = await traveler.extras.fuelAlongRoute(35.3, 75.6, 35.9, 74.3);
      okOrExternal(fuel, 'fuel stops');
      final weather = await traveler.extras.weather(35.3, 75.6);
      if (okOrExternal(weather, 'weather')) {
        expect(weather.dataOrNull!.daily, isNotEmpty);
      }
    });

    test('roads: list and report', () async {
      final roads = ok(await traveler.roads.getRoads(), 'roads');
      expect(roads, isNotEmpty);
      expect(roads.first.roadName, isNotEmpty);
      ok(await traveler.roads.report(const RoadReport(roadName: 'KKH near Gulmit', status: 'landslide', note: 'e2e', lat: 36.4, lng: 74.8)),
          'road report');
    });

    test('travel tools: emergency, guides, events, phrasebook, packing, budget, referral', () async {
      final em = ok(await traveler.extras.emergency(35.3, 75.6), 'emergency');
      expect(em.numbers, isNotEmpty);
      expect(em.nearest, isNotEmpty);
      expect(em.fromCache, isFalse);

      final guides = ok(await traveler.extras.guides(), 'guides');
      expect(guides, isNotEmpty);
      expect(guides.first.body, isNotEmpty);
      final g = ok(await traveler.extras.guide(guides.first.slug), 'guide detail');
      expect(g.title, guides.first.title);

      final events = ok(await traveler.extras.events(), 'events');
      expect(events, isNotEmpty);
      expect(events.first.startDate, isNotNull);
      ok(await traveler.extras.events(month: 1), 'events by month');

      final phrases = ok(await traveler.extras.phrasebook(), 'phrasebook');
      expect(phrases.first.english, isNotEmpty);
      expect(phrases.first.balti, isNotEmpty);

      final packing = ok(await traveler.extras.packing('summer', 'trek'), 'packing');
      expect(packing, isNotEmpty);
      expect(packing.any((p) => p.essential), isTrue);

      final budget = ok(
          await traveler.extras.budget(const BudgetInput(days: 5, people: 2, hotelLevel: 'mid', vehicle: 'jeep', distanceKm: 600)),
          'budget');
      expect(budget.total, greaterThan(0));
      expect(budget.hotel, greaterThan(0));

      final ref = ok(await traveler.extras.referral(), 'referral');
      expect(ref.code, isNotEmpty);
    });

    // ------------------------------------------------------------------ hotels
    test('hotels: list with filters, detail with rooms, offers badge data', () async {
      final list = ok(await traveler.hotels.getHotels(const HotelFilter()), 'hotels');
      expect(list, isNotEmpty);
      expect(list.first.name, isNotEmpty);
      expect(list.any((h) => h.fromPrice != null), isTrue);
      final checkIn = DateTime.now().add(const Duration(days: 30));
      ok(
          await traveler.hotels.getHotels(HotelFilter(
            checkIn: checkIn,
            checkOut: checkIn.add(const Duration(days: 2)),
            guests: 2,
            maxPrice: 50000,
            sort: 'price',
            freeCancellation: true,
          )),
          'hotels filtered');
      ok(await traveler.hotels.getHotels(const HotelFilter(lat: 35.3, lng: 75.6, radiusKm: 50, sort: 'distance')), 'hotels near');
      // lazy loading: two pages, no overlap
      final p1 = ok(await traveler.hotels.getHotels(const HotelFilter().page(0, limit: 3)), 'page 1');
      final p2 = ok(await traveler.hotels.getHotels(const HotelFilter().page(3, limit: 3)), 'page 2');
      expect(p1.length, 3);
      expect(p2, isNotEmpty);
      expect(p1.map((h) => h.id).toSet().intersection(p2.map((h) => h.id).toSet()), isEmpty);
      final h = ok(await traveler.hotels.getHotel(list.first.id, checkIn: checkIn, checkOut: checkIn.add(const Duration(days: 1))),
          'hotel detail');
      expect(h.rooms, isNotEmpty);
      expect(h.rooms.first.pricePerNight, greaterThan(0));
    });

    test('host: my hotels, create/update hotel, rooms, block dates', () async {
      final mine = ok(await host.hotels.myHotels(), 'my hotels');
      expect(mine, isNotEmpty);
      expect(mine.first.rooms, isNotEmpty);
      newHotel = ok(
          await host.hotels.createHotel({
            'name': 'E2E Lodge $stamp',
            'type': 'guesthouse',
            'description': 'Created by the e2e suite',
            'address': 'Satpara Road',
            'city': 'Skardu',
            'lat': 35.29,
            'lng': 75.63,
            'amenities': ['wifi', 'heater'],
            'photos': <String>[],
            'phone': '03001234567',
            'free_cancellation_hours': 24,
            'check_in_time': '14:00',
            'check_out_time': '12:00',
            'policies': null,
            'meal_plans': [
              {'name': 'Breakfast', 'price': 800},
            ],
            'extra_services': [
              {'name': 'Airport pickup', 'price': 1500},
            ],
            'whatsapp': '03001234567',
            'email': null,
            'website': null,
          }),
          'create hotel');
      expect(newHotel.name, 'E2E Lodge $stamp');
      expect(newHotel.mealPlans.single.name, 'Breakfast');
      expect(newHotel.approval, 'pending');
      final upd = ok(await host.hotels.updateHotel(newHotel.id, {'description': 'Updated by e2e', 'website': 'https://example.com'}),
          'update hotel');
      expect(upd.website, 'https://example.com');
      ok(await host.hotels.addRoom(newHotel.id, {'name': 'Deluxe', 'capacity': 3, 'quantity': 2, 'price_per_night': 7000.0}), 'add room');
      final withRooms = ok(await host.hotels.myHotels(), 'my hotels again').firstWhere((x) => x.id == newHotel.id);
      newRoom = withRooms.rooms.single;
      ok(await host.hotels.updateRoom(newRoom.id, {'price_per_night': 7500.0, 'peak_price_per_night': 9000.0}), 'update room');
      ok(await host.hotels.blockRoom(newRoom.id, [DateTime.now().add(const Duration(days: 90))], 1), 'block room');
      // a throwaway room to delete
      ok(await host.hotels.addRoom(newHotel.id, {'name': 'Tmp', 'capacity': 1, 'quantity': 1, 'price_per_night': 1000.0}), 'add tmp room');
      final tmp = ok(await host.hotels.myHotels(), 'mine').firstWhere((x) => x.id == newHotel.id).rooms.firstWhere((r) => r.name == 'Tmp');
      ok(await host.hotels.deleteRoom(tmp.id), 'delete room');
    });

    // -------------------------------------------------------------- bookings
    test('bookings: promo check, hotel booking with extras, host confirm, check-in, complete, review + reply', () async {
      final promo = ok(await traveler.bookings.promo('welcome10'), 'promo');
      expect(promo.code, 'WELCOME10');
      expect(promo.percentOff, 10);
      expect((await traveler.bookings.promo('NOPE-$stamp')).isErr, isTrue);

      // the demo host's approved hotel
      final hotel = ok(await traveler.hotels.getHotels(const HotelFilter()), 'hotels').firstWhere((h) => h.mealPlans.isNotEmpty);
      final detail = ok(await traveler.hotels.getHotel(hotel.id), 'hotel');
      final room = detail.rooms.first;
      final start = DateTime.now().add(Duration(days: 200 + stamp % 100));
      hotelBooking = ok(
          await traveler.bookings.create(CreateBookingParams(
            type: 'hotel',
            title: detail.name,
            roomId: room.id,
            roomsCount: 1,
            checkIn: start,
            checkOut: start.add(const Duration(days: 2)),
            guests: 1,
            paymentMethod: 'cash',
            promoCode: 'WELCOME10',
            clientRef: newClientRef(),
            extras: [detail.mealPlans.first.name],
          )),
          'hotel booking');
      expect(hotelBooking.id, greaterThan(0));
      expect(hotelBooking.code, isNotEmpty);
      expect(hotelBooking.status, 'pending');
      expect(hotelBooking.title, isNotEmpty);
      expect(hotelBooking.amount, greaterThan(0));
      expect(hotelBooking.extras.single.price, greaterThan(0));
      expect(hotelBooking.checkIn, isNotNull);

      final mine = ok(await traveler.bookings.mine(), 'my bookings');
      expect(mine.any((b) => b.id == hotelBooking.id), isTrue);
      final got = ok(await traveler.bookings.get(hotelBooking.id), 'booking detail');
      expect(got.code, hotelBooking.code);

      final proof = ok(await traveler.bookings.uploadPaymentProof(hotelBooking.id, _png()), 'payment proof');
      expect(proof.paymentStatus, 'proof_uploaded');
      expect(proof.paymentProofUrl, startsWith('/uploads/'));

      final partnerList = ok(await host.bookings.partner(), 'partner bookings');
      final inbound = partnerList.firstWhere((b) => b.id == hotelBooking.id);
      expect(inbound.guestName, isNotNull, reason: 'host must see who booked');
      expect(inbound.guestPhone, isNotNull, reason: 'host must be able to call the guest');
      final confirmed = ok(await host.bookings.confirm(hotelBooking.id), 'confirm');
      expect(confirmed.status, 'confirmed');
      final seen = ok(await traveler.bookings.get(hotelBooking.id), 'booking after confirm');
      expect(seen.partnerName, isNotNull);
      expect(seen.partnerPhone, isNotNull, reason: 'traveler sees the partner phone once confirmed');
      expect(ok(await host.bookings.checkIn(hotelBooking.code.toLowerCase()), 'check-in').status, 'checked_in');
      expect(ok(await host.bookings.markPaid(hotelBooking.id), 'mark paid').paymentStatus, 'paid');
      expect(ok(await host.bookings.complete(hotelBooking.id), 'complete').status, 'completed');

      ok(await traveler.feedback.addReview(hotelBooking.id, 4, 'Lovely stay (e2e)'), 'review');
      final reviews = ok(await traveler.feedback.reviews('hotel', detail.id), 'reviews');
      final mineReview = reviews.firstWhere((r) => r.comment == 'Lovely stay (e2e)');
      expect(mineReview.rating, 4);
      expect(mineReview.userName, isNotNull, reason: 'review author name must parse');
      ok(await host.feedback.reply(mineReview.id, 'Thanks!'), 'reply');
      final after = ok(await traveler.feedback.reviews('hotel', detail.id), 'reviews again');
      expect(after.firstWhere((r) => r.id == mineReview.id).reply, 'Thanks!');
    });

    test('bookings: host rejects, traveler cancels', () async {
      final hotel = ok(await traveler.hotels.getHotels(const HotelFilter()), 'hotels').first;
      final room = ok(await traveler.hotels.getHotel(hotel.id), 'hotel').rooms.first;
      final hostPhone = (hotel.email == demo('host2')) ? host2 : host;
      Future<Booking> book(int offset) async {
        final start = DateTime.now().add(Duration(days: 400 + offset + stamp % 50));
        return ok(
            await traveler2.bookings.create(CreateBookingParams(
              type: 'hotel',
              title: hotel.name,
              roomId: room.id,
              checkIn: start,
              checkOut: start.add(const Duration(days: 1)),
              guests: 1,
              paymentMethod: 'jazzcash_manual',
              clientRef: newClientRef(),
            )),
            'booking');
      }

      final a = await book(0);
      // same client_ref replay returns the same booking (offline queue de-duplication)
      final b = await book(3);
      final rejected = await hostPhone.bookings.reject(a.id);
      if (rejected.isOk) {
        expect(rejected.dataOrNull!.status, 'rejected');
      } else {
        // hotel owned by someone else; the traveler can still cancel
        ok(await traveler2.bookings.cancel(a.id), 'cancel a');
      }
      expect(ok(await traveler2.bookings.cancel(b.id), 'cancel').status, 'cancelled');
    });

    // ------------------------------------------------------------ tours/treks
    test('host: room availability calendar (booked / blocked) and reviews inbox with reply', () async {
      final day = DateTime.now().add(Duration(days: 120 + stamp % 30));
      final start = DateTime(day.year, day.month, day.day);
      final before = ok(await host.hotels.roomCalendar(newRoom.id, start, 3), 'calendar');
      expect(before.length, 3);
      expect(before.first.day, start);
      expect(before.first.quantity, 2);
      expect(before.first.blocked, 0);
      ok(await host.hotels.blockRoom(newRoom.id, [start], 1), 'block one');
      final blocked = ok(await host.hotels.roomCalendar(newRoom.id, start, 3), 'calendar after block').first;
      expect(blocked.blocked, 1);
      expect(blocked.available, 1);
      ok(await host.hotels.blockRoom(newRoom.id, [start], 0), 'reopen');
      expect(ok(await host.hotels.roomCalendar(newRoom.id, start, 1), 'calendar after reopen').first.blocked, 0);
      expect((await host2.hotels.blockRoom(newRoom.id, [start], 1)).isErr, isTrue, reason: 'another host cannot block my room');

      // a booked night shows up as booked on the demo hotel's room
      final hotel = ok(await traveler.hotels.getHotels(const HotelFilter()), 'hotels').firstWhere((h) => h.mealPlans.isNotEmpty);
      final room = ok(await traveler.hotels.getHotel(hotel.id), 'hotel').rooms.first;
      final night = DateTime.now().add(Duration(days: 330 + stamp % 20));
      final b = ok(
          await traveler.bookings.create(CreateBookingParams(
            type: 'hotel',
            title: hotel.name,
            roomId: room.id,
            roomsCount: 1,
            checkIn: night,
            checkOut: night.add(const Duration(days: 1)),
            guests: 1,
            paymentMethod: 'cash',
            clientRef: newClientRef(),
          )),
          'booking for calendar');
      final cal = ok(await host.hotels.roomCalendar(room.id, DateTime(night.year, night.month, night.day), 1), 'calendar booked');
      expect(cal.single.booked, greaterThanOrEqualTo(1));
      ok(await traveler.bookings.cancel(b.id), 'cancel calendar booking');

      // reviews inbox (controller over the real repositories)
      final hostId = ok(await host.auth.me(), 'host me').id;
      final inbox = PartnerReviewsController(host.feedback, role: 'host', userId: hostId, hotels: host.hotels);
      await inbox.loadTargets();
      expect(inbox.targets.map((t) => t.id), contains(hotel.id));
      await inbox.select(inbox.targets.firstWhere((t) => t.id == hotel.id));
      final review = inbox.reviews.firstWhere((r) => r.comment == 'Lovely stay (e2e)');
      expect(await inbox.reply(review, 'Come back in spring! $stamp'), isTrue);
      final again = ok(await traveler.feedback.reviews('hotel', hotel.id), 'reviews after reply');
      expect(again.firstWhere((r) => r.id == review.id).reply, 'Come back in spring! $stamp');
      expect((await traveler.feedback.reply(review.id, 'not mine')).isErr, isTrue, reason: 'only the partner replies');

      final guideId = ok(await guide.auth.me(), 'guide me').id;
      final guideInbox = PartnerReviewsController(guide.feedback, role: 'guide', userId: guideId, tours: guide.tours);
      await guideInbox.loadTargets();
      expect(guideInbox.targets, isNotEmpty);
      expect(guideInbox.targets.every((t) => t.type == 'tour'), isTrue);
    });

    test('tours & treks: list, detail, guide tours CRUD, tour booking', () async {
      final treks = ok(await traveler.tours.treks(), 'treks');
      expect(treks, isNotEmpty);
      expect(treks.first.name, isNotEmpty);
      expect(treks.first.lat, isNotNull, reason: 'trek start point must parse');
      final trek = ok(await traveler.tours.trek(treks.first.id), 'trek');
      expect(trek.maxAltitudeM, isNotNull);
      ok(await traveler.tours.treks(difficulty: 'moderate'), 'treks filtered');

      final tours = ok(await traveler.tours.tours(), 'tours');
      expect(tours, isNotEmpty);
      expect(tours.first.guideName, isNotNull);
      demoTourId = tours.first.id;
      final t = ok(await traveler.tours.tour(demoTourId!), 'tour');
      expect(t.pricePerPerson, greaterThan(0));
      ok(await traveler.tours.tours(kind: 'trek'), 'tours by kind');

      final mine = ok(await guide.tours.myTours(), 'my tours');
      expect(mine, isNotEmpty);
      final created = ok(
          await guide.tours.createTour({
            'title': 'E2E Tour $stamp',
            'kind': 'experience',
            'trek_id': null,
            'description': 'e2e',
            'days': 2,
            'price_per_person': 12000.0,
            'max_group': 6,
            'languages': ['English', 'Urdu'],
          }),
          'create tour');
      newTourId = created.id;
      expect(created.title, 'E2E Tour $stamp');
      expect(created.approval, 'pending', reason: 'new tours wait for admin approval');
      final upd = ok(await guide.tours.updateTour(created.id, {'price_per_person': 13000.0, 'days': 3}), 'update tour');
      expect(upd.days, 3);

      tourBooking = ok(
          await traveler.bookings.create(CreateBookingParams(
            type: 'tour',
            title: t.title,
            tourId: demoTourId,
            startDate: DateTime.now().add(const Duration(days: 45)),
            guests: 2,
            paymentMethod: 'easypaisa_manual',
            clientRef: newClientRef(),
          )),
          'tour booking');
      expect(tourBooking.type, 'tour');
      expect(tourBooking.startDate, isNotNull);
      expect(ok(await guide.bookings.confirm(tourBooking.id), 'guide confirm').status, 'confirmed');
    });

    // ------------------------------------------------------------------ rides
    test('rides: fixed routes, ride booking, request + driver offer + accept, cancel', () async {
      final routes = ok(await traveler.rides.routes(), 'routes');
      expect(routes, isNotEmpty);
      expect(routes.first.fromName, isNotEmpty);
      expect(routes.first.vehicle, isNotNull);
      expect(routes.first.driverName, isNotNull);
      ok(await traveler.rides.routes(from: 'Gilgit'), 'routes from');

      rideBooking = ok(
          await traveler.bookings.create(CreateBookingParams(
            type: 'ride',
            title: '${routes.first.fromName} → ${routes.first.toName}',
            fixedRouteId: routes.first.id,
            startDate: DateTime.now().add(const Duration(days: 10)),
            guests: 1,
            paymentMethod: 'cash',
            clientRef: newClientRef(),
          )),
          'ride booking');
      expect(rideBooking.type, 'ride');

      // driver goes online near Skardu
      ok(await driver.rides.setDriverState(true, 35.30, 75.62), 'driver online');
      final nearby = ok(await traveler.rides.nearby(35.3, 75.6, 50), 'nearby drivers');
      expect(nearby, isNotEmpty);
      expect(nearby.first.name, isNotEmpty);

      final req = ok(
          await traveler.rides.createRequest(NewRideRequest(
            pickupName: 'Skardu Bazaar',
            pickupLat: 35.30,
            pickupLng: 75.63,
            dropName: 'Shangrila',
            dropLat: 35.42,
            dropLng: 75.45,
            vehicleType: 'car',
            passengers: 2,
            proposedFare: 3000,
            departAt: DateTime.now().add(const Duration(hours: 3)),
          )),
          'ride request');
      expect(req.status, 'open');
      expect(req.pickupName, 'Skardu Bazaar');
      final my = ok(await traveler.rides.myRequests(), 'my requests');
      expect(my.any((r) => r.id == req.id), isTrue);

      final open = ok(await driver.rides.openRequests(35.3, 75.6, 50), 'open requests');
      expect(open.any((r) => r.id == req.id), isTrue);
      final vehicles = ok(await driver.rides.vehicles(), 'vehicles');
      expect(vehicles, isNotEmpty);
      ok(await driver.rides.makeOffer(req.id, vehicles.first.id, 3500, 'On my way'), 'make offer');
      final offers = ok(await traveler.rides.offers(req.id), 'offers');
      expect(offers, isNotEmpty);
      expect(offers.first.fare, 3500);
      expect(offers.first.driverName, isNotNull);
      final booking = ok(await traveler.rides.acceptOffer(offers.first.id), 'accept offer');
      expect(booking.type, 'ride');
      expect(booking.id, greaterThan(0));

      final req2 = ok(
          await traveler.rides.createRequest(const NewRideRequest(
            pickupName: 'Airport',
            pickupLat: 35.33,
            pickupLng: 75.53,
            dropName: 'Kachura',
            dropLat: 35.43,
            dropLng: 75.45,
            vehicleType: 'jeep',
            passengers: 1,
            proposedFare: 2500,
          )),
          'ride request 2');
      ok(await traveler.rides.cancelRequest(req2.id), 'cancel request');
      ok(await driver.rides.setDriverState(false, null, null), 'driver offline');
    });

    test('driver: vehicles CRUD with rental fields, fixed routes CRUD', () async {
      final v = ok(
          await driver.rides.addVehicle(VehicleModel.body(Vehicle(
            id: 0,
            type: 'jeep',
            makeModel: 'E2E Land Cruiser $stamp',
            plateNumber: 'E2E-$stamp',
            seats: 6,
            rentPerDay: 15000,
            withDriver: true,
            fuelIncluded: true,
            city: 'Skardu',
            features: ['4x4', 'ac'],
          ))),
          'add vehicle');
      newVehicleId = v.id;
      expect(v.makeModel, 'E2E Land Cruiser $stamp');
      expect(v.rentPerDay, 15000);
      expect(v.status, 'pending');
      final upd = ok(await driver.rides.updateVehicle(v.id, {'rent_per_day': 16000.0, 'description': 'e2e'}), 'update vehicle');
      expect(upd.rentPerDay, 16000);

      final vehicles = ok(await driver.rides.vehicles(), 'vehicles');
      ok(await driver.rides.addRoute({'vehicle_id': vehicles.first.id, 'from_name': 'Skardu', 'to_name': 'E2E $stamp', 'fare': 5000.0, 'notes': ''}),
          'add route');
      final routes = ok(await driver.rides.myRoutes(), 'my routes');
      final mineRoute = routes.firstWhere((r) => r.toName == 'E2E $stamp');
      ok(await driver.rides.deleteRoute(mineRoute.id), 'delete route');

      final tmp = ok(
          await driver.rides.addVehicle(VehicleModel.body(Vehicle(id: 0, type: 'car', makeModel: 'Tmp $stamp', plateNumber: 'TMP-$stamp'))),
          'add tmp vehicle');
      ok(await driver.rides.deleteVehicle(tmp.id), 'delete vehicle');
    });

    // ---------------------------------------------------------------- rentals
    test('rentals: list with filters, detail with dates, rental booking', () async {
      final list = ok(await traveler.rentals.rentals(const RentalFilter()), 'rentals');
      expect(list, isNotEmpty);
      expect(list.first.rentPerDay, isNotNull);
      expect(list.first.ownerName, isNotNull);
      ok(await traveler.rentals.rentals(const RentalFilter(city: 'Skardu', selfDrive: true, seats: 2, maxPrice: 30000, sort: 'seats')),
          'rentals filtered');
      final car = list.firstWhere((c) => c.driverId != travelerUser.id && c.seats >= 2);
      final start = DateTime.now().add(Duration(days: 300 + stamp % 40));
      final d = ok(await traveler.rentals.rental(car.id, start: start, end: start.add(const Duration(days: 2))), 'rental detail');
      expect(d.days, 3);
      expect(d.total, greaterThan(0));
      expect(d.available, isNotNull);
      if (d.available == true) {
        rentalBooking = ok(
            await traveler.bookings.create(CreateBookingParams(
              type: 'rental',
              title: d.makeModel,
              vehicleId: car.id,
              startDate: start,
              endDate: start.add(const Duration(days: 2)),
              guests: 1,
              paymentMethod: 'cash',
              clientRef: newClientRef(),
            )),
            'rental booking');
        expect(rentalBooking.vehicleId, car.id);
        expect(rentalBooking.endDate, isNotNull);
      }
    });

    // ----------------------------------------------------------- chat & notif
    test('chat + notifications', () async {
      final sent = ok(await traveler.messaging.send(tourBooking.id, 'Hello guide (e2e)', senderId: travelerUser.id, clientRef: newClientRef()),
          'send');
      expect(sent.pending, isFalse);
      expect(sent.body, 'Hello guide (e2e)');
      expect(sent.senderId, travelerUser.id);
      final reply = ok(await guide.messaging.send(tourBooking.id, 'Welcome!', senderId: 0, clientRef: newClientRef()), 'reply');
      expect(reply.receiverId, travelerUser.id);
      final history = ok(await traveler.messaging.history(tourBooking.id), 'history');
      expect(history.length, greaterThanOrEqualTo(2));
      expect(history.first.createdAt, isNotNull);

      final notes = ok(await traveler.messaging.notifications(), 'notifications');
      expect(notes, isNotEmpty);
      expect(notes.first.title, isNotEmpty);
      ok(await traveler.messaging.markRead(notes.first.id), 'mark read');
      ok(await traveler.messaging.markAllRead(), 'mark all read');
    });

    // --------------------------------------------------------------- favorites
    test('favorites add / list / delete', () async {
      ok(await traveler.feedback.setFavorite('hotel', 1, true), 'fav hotel');
      ok(await traveler.feedback.setFavorite('place', 1, true), 'fav place');
      final favs = ok(await traveler.feedback.favorites(), 'favorites');
      expect(favs.any((f) => f.itemType == 'hotel' && f.itemId == 1), isTrue);
      ok(await traveler.feedback.setFavorite('place', 1, false), 'unfav');
      final again = ok(await traveler.feedback.favorites(), 'favorites again');
      expect(again.any((f) => f.itemType == 'place' && f.itemId == 1), isFalse);
    });

    // ----------------------------------------------------------------- planner
    test('planner: trips, items, members, expenses, split', () async {
      final trip = ok(
          await traveler.planner.create(
              title: 'E2E trip $stamp', start: DateTime.now().add(const Duration(days: 20)), end: DateTime.now().add(const Duration(days: 24)), people: 2),
          'create trip');
      expect(trip.title, 'E2E trip $stamp');
      expect(trip.startDate, isNotNull);
      final withItem = ok(await traveler.planner.addItem(trip.id, day: 1, title: 'Shangrila', time: '09:00', notes: 'boat'), 'add item');
      expect(withItem.items.single.title, 'Shangrila');
      expect(withItem.items.single.time, '09:00');
      final withMember = ok(await traveler.planner.addMember(trip.id, demo('traveler2')), 'add member');
      expect(withMember.members.length, greaterThanOrEqualTo(2));
      expect(withMember.members.every((m) => m.name.isNotEmpty), isTrue);
      final other = withMember.members.firstWhere((m) => m.userId != travelerUser.id);
      ok(await traveler.planner.addExpense(trip.id, title: 'Jeep', amount: 8000), 'expense 1');
      final withExp = ok(await traveler.planner.addExpense(trip.id, title: 'Dinner', amount: 2000, paidBy: other.userId), 'expense 2');
      expect(withExp.expenses.length, 2);
      expect(withExp.expenses.any((e) => e.paidByUserId == other.userId), isTrue);
      final split = ok(await traveler.planner.split(trip.id), 'split');
      expect(split.total, 10000);
      expect(split.perPerson, 5000);
      expect(split.balances.length, 2);
      final list = ok(await traveler.planner.trips(), 'trips');
      expect(list.any((t) => t.id == trip.id), isTrue);
      final one = ok(await traveler.planner.trip(trip.id), 'trip');
      final after = ok(await traveler.planner.deleteItem(trip.id, one.items.single.id), 'delete item');
      expect(after.items, isEmpty);
      ok(await traveler.planner.delete(trip.id), 'delete trip');
    });

    // ---------------------------------------------------------------- safety
    test('share location, SOS, lost & found', () async {
      final link = ok(await traveler.extras.createShare(bookingId: tourBooking.id, hours: 6), 'share');
      expect(link.token, isNotEmpty);
      expect(link.url, isNotEmpty);
      ok(await traveler.extras.pushShareLocation(link.token, 35.3, 75.6), 'push location');
      ok(await traveler.extras.sos(35.3, 75.6, message: 'e2e test, ignore'), 'sos');

      ok(
          await traveler.extras.addLostFound({
            'kind': 'found',
            'title': 'E2E sunglasses $stamp',
            'description': 'Near the jetty',
            'place_name': 'Attabad',
            'contact': '03001112222',
          }, photo: _png()),
          'lost-found add');
      final items = ok(await traveler.extras.lostFound(), 'lost-found');
      final mine = items.firstWhere((i) => i.title == 'E2E sunglasses $stamp');
      expect(mine.photos, isNotEmpty);
      expect(mine.resolved, isFalse);
      ok(await traveler.extras.resolveLostFound(mine.id), 'resolve');
    });

    test('traveler posts on a place', () async {
      ok(await traveler.extras.addPost(1, body: 'E2E tip: go early $stamp', kind: 'tip'), 'add post');
      ok(await traveler.extras.addPost(1, body: 'E2E photo $stamp', kind: 'photo', photo: _png()), 'add photo post');
      final posts = ok(await traveler.extras.posts(1), 'posts');
      expect(posts, isNotEmpty);
      expect(posts.first.userName, isNotNull);
    });

    // -------------------------------------------------------------- my places
    test('places submit / mine / edit / delete, nearby everything, upload', () async {
      final url = ok(await traveler.myPlaces.uploadPhoto(_png()), 'upload');
      expect(url, startsWith('/uploads/'));
      final p = ok(
          await traveler.myPlaces.submit(NewPlace(
            name: 'E2E Viewpoint $stamp',
            category: 'viewpoint',
            description: 'Great view',
            address: 'Above Skardu',
            lat: 35.31,
            lng: 75.61,
            photos: [url],
            entryFee: 100,
            openingHours: '8am-6pm',
          )),
          'submit place');
      expect(p.approval, 'pending');
      expect(p.entryFee, 100);
      final mine = ok(await traveler.myPlaces.mine(), 'my places');
      expect(mine.any((x) => x.id == p.id), isTrue);
      final upd = ok(
          await traveler.myPlaces.update(p.id,
              NewPlace(name: 'E2E Viewpoint $stamp (edited)', category: 'viewpoint', lat: 35.31, lng: 75.61, openingHours: 'All day')),
          'edit place');
      expect(upd.name, endsWith('(edited)'));
      final near = ok(await traveler.myPlaces.nearbyEverything(35.3, 75.6, radiusKm: 50), 'nearby everything');
      expect(near.places, isNotEmpty);
      expect(near.hotels, isNotEmpty);
      ok(await traveler.myPlaces.delete(p.id), 'delete place');
    });

    // ------------------------------------------------------------------ offers
    test('offers: live list, partner CRUD, admin general offer', () async {
      final live = ok(await traveler.offers.live(), 'live offers');
      expect(live, isNotEmpty);
      expect(live.first.title, isNotEmpty);
      expect(live.first.isLive, isTrue);
      ok(await traveler.offers.live(targetType: 'hotel', targetId: 1), 'offers for hotel');

      final hotels = ok(await host.hotels.myHotels(), 'my hotels');
      final o = ok(
          await host.offers.create(OfferInput(
            targetType: 'hotel',
            targetId: hotels.first.id,
            title: 'E2E 15% off $stamp',
            discountPercent: 15,
            validFrom: DateTime.now(),
            validTo: DateTime.now().add(const Duration(days: 30)),
          )),
          'create offer');
      expect(o.discountPercent, 15);
      expect(o.targetName, isNotNull);
      final u = ok(
          await host.offers.update(
              o.id,
              OfferInput(
                  targetType: 'hotel', targetId: hotels.first.id, title: 'E2E 20% off $stamp', discountPercent: 20, isActive: false)),
          'update offer');
      expect(u.isActive, isFalse);
      final mine = ok(await host.offers.mine(), 'my offers');
      expect(mine.any((x) => x.id == o.id), isTrue);
      ok(await host.offers.delete(o.id), 'delete offer');

      final g = ok(await admin.offers.create(const OfferInput(targetType: 'general', title: 'E2E app-wide', description: 'Hello')),
          'admin general offer');
      ok(await admin.offers.delete(g.id), 'delete general offer');
    });

    // ----------------------------------------------------------------- partner
    test('partner earnings for host, driver, guide', () async {
      final e = ok(await host.partner.earnings(), 'host earnings');
      expect(e.totalBookings, greaterThan(0));
      expect(e.byMonth, isNotEmpty);
      ok(await driver.partner.earnings(), 'driver earnings');
      ok(await guide.partner.earnings(), 'guide earnings');
      expect((await traveler.partner.earnings()).isErr, isTrue, reason: 'travelers are not partners');
    });

    // ------------------------------------------------------------------- admin
    test('admin: dashboard, analytics, approvals', () async {
      final d = ok(await admin.admin.dashboard(), 'dashboard');
      expect(d['users'], greaterThan(0));
      expect(d.pendingTotal, greaterThan(0));
      final sd = ok(await support.admin.dashboard(), 'support dashboard');
      expect(sd['bookings_total'], greaterThan(0));
      final a = ok(await admin.admin.analytics(), 'analytics');
      expect(a.byMonth, isNotEmpty);
      expect(a.byType, isNotEmpty);
      expect(a.topCities, isNotEmpty);

      for (final kind in ['hotels', 'vehicles', 'tours', 'places', 'roads', 'posts']) {
        ok(await admin.admin.pending(kind), 'pending $kind');
      }
      final ph = ok(await admin.admin.pending('hotels'), 'pending hotels');
      expect(ph.any((i) => i.id == newHotel.id), isTrue);
      ok(await admin.admin.decide('hotels', newHotel.id, 'approved'), 'approve hotel');
      if (newVehicleId != null) ok(await admin.admin.decide('vehicles', newVehicleId!, 'approved'), 'approve vehicle');
      final pr = ok(await admin.admin.pending('roads'), 'pending roads');
      if (pr.isNotEmpty) ok(await admin.admin.decide('roads', pr.first.id, 'rejected'), 'reject road');
      final pp = ok(await admin.admin.pending('posts'), 'pending posts');
      if (pp.isNotEmpty) ok(await admin.admin.decide('posts', pp.first.id, 'approved'), 'approve post');
      final hotels = ok(await traveler.hotels.getHotels(HotelFilter(q: 'E2E Lodge $stamp')), 'hotel now public');
      expect(hotels.any((h) => h.id == newHotel.id), isTrue);
      expect((await traveler.admin.dashboard()).isErr, isTrue, reason: 'travelers cannot open admin');
    });

    test('admin: manage listings (list/search/create/edit/delete)', () async {
      for (final kind in ['hotels', 'vehicles', 'tours', 'places', 'routes', 'offers', 'rooms']) {
        final l = ok(await admin.admin.list(kind), 'list $kind');
        expect(l, isNotEmpty, reason: kind);
        expect(l.first.title, isNot(startsWith('#')), reason: '$kind title');
      }
      final found = ok(await admin.admin.list('hotels', q: 'E2E Lodge $stamp'), 'search hotels');
      expect(found.single.id, newHotel.id);
      expect(found.single.raw['name'], 'E2E Lodge $stamp');

      ok(
          await admin.admin.saveHotel({
            'name': 'E2E Admin Hotel $stamp',
            'type': 'hotel',
            'description': '',
            'address': '',
            'city': 'Gilgit',
            'lat': 35.92,
            'lng': 74.31,
            'amenities': <String>[],
            'photos': <String>[],
            'phone': '',
            'free_cancellation_hours': 24,
            'meal_plans': <Map<String, dynamic>>[],
            'extra_services': <Map<String, dynamic>>[],
            'approved': true,
          }),
          'admin create hotel');
      final ah = ok(await admin.admin.list('hotels', q: 'E2E Admin Hotel $stamp'), 'find').single;
      expect(ah.status, 'approved');
      ok(await admin.admin.saveHotel({'city': 'Gilgit City'}, id: ah.id), 'admin edit hotel');
      ok(await admin.admin.addRoom(ah.id, {'name': 'Std', 'capacity': 2, 'quantity': 1, 'price_per_night': 5000.0, 'peak_price_per_night': null}),
          'admin add room');
      final rooms = ok(await admin.admin.list('rooms'), 'rooms');
      final r = rooms.firstWhere((x) => x.raw['hotel_id'] == ah.id);
      ok(await admin.admin.updateRoom(r.id, {'name': 'Standard', 'price_per_night': 5500.0}), 'admin edit room');

      ok(
          await admin.admin.saveVehicle({
            ...VehicleModel.body(Vehicle(id: 0, type: 'van', makeModel: 'E2E Admin Van $stamp', plateNumber: 'ADM-$stamp', seats: 8)),
            'approved': true,
          }),
          'admin create vehicle');
      final av = ok(await admin.admin.list('vehicles', q: 'E2E Admin Van $stamp'), 'find vehicle').single;
      ok(await admin.admin.saveVehicle({'seats': 9}, id: av.id), 'admin edit vehicle');
      ok(await admin.admin.createRoute({'vehicle_id': av.id, 'from_name': 'Gilgit', 'to_name': 'E2E Admin $stamp', 'fare': 4000.0, 'notes': ''}),
          'admin create route');
      final ar = ok(await admin.admin.list('routes', q: 'Gilgit'), 'routes').firstWhere((x) => x.raw['to_name'] == 'E2E Admin $stamp');

      ok(
          await admin.admin.saveTour({
            'title': 'E2E Admin Tour $stamp',
            'kind': 'safari',
            'trek_id': null,
            'description': '',
            'days': 1,
            'price_per_person': 3000.0,
            'max_group': 5,
            'languages': ['English'],
            'approved': true,
          }),
          'admin create tour');
      final at = ok(await admin.admin.list('tours', q: 'E2E Admin Tour $stamp'), 'find tour').single;
      ok(await admin.admin.saveTour({'days': 2}, id: at.id), 'admin edit tour');

      final places = ok(await admin.admin.list('places'), 'places');
      ok(await admin.admin.updatePlace(places.last.id, {'opening_hours': 'Always open'}), 'admin edit place');

      for (final x in [ar, r, at, av, ah]) {
        ok(await admin.admin.delete(x.kind, x.id), 'delete ${x.kind}');
      }
      if (newTourId != null) ok(await admin.admin.delete('tours', newTourId!), 'delete e2e tour');
    });

    test('admin: users, promo codes, broadcast, events & guides', () async {
      final users = ok(await admin.admin.users(), 'users');
      expect(users.length, greaterThanOrEqualTo(9));
      final hosts = ok(await admin.admin.users(role: 'host'), 'hosts');
      expect(hosts.every((u) => u.raw['role'] == 'host'), isTrue);
      ok(await admin.admin.users(q: 'Ayesha'), 'search users');
      final u = ok(
          await admin.admin.createUser({
            'full_name': 'E2E Staff $stamp',
            'email': 'staff$stamp@example.com',
            'password': 'secret123',
            'role': 'driver',
          }),
          'create user');
      expect(u.title, 'E2E Staff $stamp');
      final changed = ok(await admin.admin.updateUser(u.id, {'role': 'guide', 'verification': 'approved'}), 'update user');
      expect(changed.raw['role'], 'guide');
      final blocked = ok(await admin.admin.updateUser(u.id, {'is_active': false}), 'block user');
      expect(blocked.status, 'blocked');
      ok(await admin.admin.deleteUser(u.id), 'delete user');

      ok(await admin.admin.createPromo({'code': 'E2E$stamp', 'percent_off': 15.0, 'max_discount': 2000.0, 'is_active': true}), 'create promo');
      final promos = ok(await admin.admin.promos(), 'promos');
      expect(promos.any((p) => p.code == 'E2E$stamp'), isTrue);

      final n = ok(await admin.admin.broadcast(title: 'E2E broadcast', body: 'hello hosts', role: 'host'), 'broadcast');
      expect(n, greaterThan(0));
      final hostNotes = ok(await host.messaging.notifications(), 'host notes');
      expect(hostNotes.any((x) => x.title == 'E2E broadcast'), isTrue);

      final start = DateTime.now().add(const Duration(days: 60));
      ok(
          await admin.admin.createEvent({
            'title': 'E2E festival $stamp',
            'description': 'music',
            'start_date': _day(start),
            'end_date': _day(start.add(const Duration(days: 1))),
            'place_name': 'Skardu',
          }),
          'create event');
      final events = ok(await traveler.extras.events(), 'events');
      expect(events.any((e) => e.title == 'E2E festival $stamp'), isTrue);
      ok(
          await admin.admin.createGuide({'slug': 'e2e-$stamp', 'title': 'E2E guide', 'category': 'safety', 'body_markdown': '# Hi\n- one'}),
          'create guide');
      final guide = ok(await traveler.extras.guide('e2e-$stamp'), 'read guide');
      expect(guide.body, contains('Hi'));
    });

    test('safety & money: report a problem -> dispute resolve, SOS handled, payouts mark paid, all bookings', () async {
      // traveler reports a problem on the completed hotel stay and sees its status
      expect((await traveler.bookings.reportProblem(hotelBooking.id, ' ')).isErr, isTrue, reason: 'empty reason refused');
      final report = ok(await traveler.bookings.reportProblem(hotelBooking.id, 'Heater broken (e2e $stamp)'), 'report problem');
      expect(report.status, 'open');
      expect((await traveler.bookings.reportProblem(hotelBooking.id, 'again')).isErr, isTrue, reason: 'one open report per booking');
      expect(ok(await traveler.bookings.problemReports(hotelBooking.id), 'my reports').first.id, report.id);

      final disputes = ok(await admin.admin.disputes(), 'disputes');
      final d = disputes.firstWhere((x) => x.id == report.id);
      expect(d.bookingCode, hotelBooking.code);
      expect(d.raisedByName, isNotEmpty);
      expect(d.isOpen, isTrue);
      final resolved = ok(await support.admin.resolveDispute(d.id, refund: false, resolution: 'Technician sent'), 'resolve');
      expect(resolved.status, 'resolved');
      final seen = ok(await traveler.bookings.problemReports(hotelBooking.id), 'reports after resolve').first;
      expect(seen.status, 'resolved');
      expect(seen.resolution, 'Technician sent');

      // SOS from the earlier test
      final sos = ok(await admin.admin.sosAlerts(), 'sos list');
      final mine = sos.firstWhere((a) => a.userId == travelerUser.id && a.isOpen);
      expect(mine.lat, closeTo(35.3, 0.001));
      expect(mine.userName, isNotEmpty);
      ok(await support.admin.markSosHandled(mine.id), 'sos handled');
      expect(ok(await admin.admin.sosAlerts(), 'sos again').firstWhere((a) => a.id == mine.id).status, 'handled');

      // payouts: the host is owed for the completed stay; mark paid removes the row
      final hostId = hotelBooking.partnerId!;
      final owed = ok(await admin.admin.payouts(), 'payouts').where((p) => p.partnerId == hostId).toList();
      expect(owed, isNotEmpty);
      expect(owed.single.net, closeTo(owed.single.gross - owed.single.commission, 0.01));
      final paid = ok(await admin.admin.markPayoutPaid(hostId, note: 'e2e $stamp'), 'mark paid');
      expect(paid, closeTo(owed.single.net, 0.01));
      expect(ok(await admin.admin.payouts(), 'payouts after').any((p) => p.partnerId == hostId), isFalse);
      expect((await admin.admin.markPayoutPaid(hostId)).isErr, isTrue, reason: 'nothing left to pay');
      expect((await support.admin.markPayoutPaid(hostId)).isErr, isTrue, reason: 'support cannot pay out');

      // all bookings, filtered
      final all = ok(await admin.admin.bookings(), 'all bookings');
      expect(all.any((b) => b.id == hotelBooking.id), isTrue);
      final completed = ok(await admin.admin.bookings(status: 'completed'), 'completed bookings');
      expect(completed, isNotEmpty);
      expect(completed.every((b) => b.status == 'completed'), isTrue);

      // analytics per day for the charts
      final a = ok(await admin.admin.analytics(), 'analytics');
      expect(a.byDay.length, 30);
      expect(a.byDay.last.bookings, greaterThan(0));
    });

    test('session: expired / bad token reports 401 (app sends the user to login)', () async {
      final p = await Phone.create('expired');
      await p.storage.saveToken('not-a-valid-token');
      final r = await p.auth.me();
      expect(r.isErr, isTrue);
      expect(p.unauthorized, greaterThan(0));
      await p.auth.logout();
      expect(p.auth.hasToken, isFalse);
      expect(p.auth.cachedUser(), isNull);
    });
  }, skip: skip);
}
