import 'package:flutter_test/flutter_test.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/features/admin/domain/entities/admin_entities.dart';
import 'package:skardu_travel/features/bookings/data/models/booking_model.dart';
import 'package:skardu_travel/features/bookings/domain/repositories/bookings_repository.dart';
import 'package:skardu_travel/features/hotels/data/models/hotel_model.dart';
import 'package:skardu_travel/features/my_places/domain/entities/new_place.dart';
import 'package:skardu_travel/features/offers/data/models/offer_model.dart';
import 'package:skardu_travel/features/offers/domain/entities/offer.dart';
import 'package:skardu_travel/features/places/data/models/place_model.dart';
import 'package:skardu_travel/features/rentals/data/models/rental_model.dart';
import 'package:skardu_travel/features/rentals/domain/entities/rental.dart';
import 'package:skardu_travel/features/rentals/domain/entities/rental_filter.dart';
import 'package:skardu_travel/features/rides/data/models/ride_models.dart';

Map<String, dynamic> _offerJson({int id = 1, num percent = 20, bool live = true, String type = 'hotel', int? target = 7}) => {
      'id': id,
      'target_type': type,
      'target_id': target,
      'target_name': 'Shangrila View',
      'title': 'Winter deal',
      'description': '20% off in winter',
      'discount_percent': percent,
      'special_price': null,
      'image': '/uploads/deal.jpg',
      'valid_from': '2026-12-01',
      'valid_to': '2027-02-28',
      'is_active': true,
      'is_live': live,
    };

Map<String, dynamic> _carJson() => {
      'id': 4,
      'driver_id': 9,
      'type': 'jeep',
      'make_model': 'Toyota Land Cruiser',
      'seats': '7',
      'photos': ['/uploads/lc.jpg'],
      'rent_per_day': 15000,
      'with_driver': true,
      'self_drive': false,
      'fuel_included': 1,
      'city': 'Skardu',
      'features': ['4wd', 'roof_rack'],
      'description': 'Deosai ready',
      'owner_name': 'Ali Driver',
      'owner_badges': ['verified'],
      'offers': [_offerJson(id: 2, percent: 10, type: 'vehicle', target: 4), _offerJson(id: 3, percent: 15, type: 'vehicle', target: 4)],
      'available': true,
      'days': 3,
      'total': 45000,
    };

void main() {
  group('Offer', () {
    test('OfferModel.fromJson parses every field', () {
      final o = OfferModel.fromJson(_offerJson());
      expect(o.id, 1);
      expect(o.targetType, 'hotel');
      expect(o.targetId, 7);
      expect(o.targetName, 'Shangrila View');
      expect(o.discountPercent, 20);
      expect(o.validFrom, DateTime(2026, 12, 1));
      expect(o.validTo, DateTime(2027, 2, 28));
      expect(o.isLive, isTrue);
      expect(o.isGeneral, isFalse);
      expect(o.badgeLabel(Fmt.pkr), '-20%');
    });

    test('badge falls back to the special price, then "Deal"', () {
      final price = OfferModel.fromJson({..._offerJson(percent: 0), 'special_price': 30000});
      expect(price.badgeLabel(Fmt.pkr), 'Rs 30,000');
      final plain = OfferModel.fromJson({..._offerJson(percent: 0)});
      expect(plain.badgeLabel(Fmt.pkr), 'Deal');
    });

    test('best() picks the biggest live discount', () {
      final list = [
        OfferModel.fromJson(_offerJson(id: 1, percent: 10)),
        OfferModel.fromJson(_offerJson(id: 2, percent: 40, live: false)),
        OfferModel.fromJson(_offerJson(id: 3, percent: 25)),
      ];
      expect(Offer.best(list)?.id, 3);
      expect(Offer.best(const []), isNull);
    });

    test('OfferInput validates and serialises', () {
      const general = OfferInput(targetType: 'general', title: 'Eid sale', discountPercent: 10);
      expect(general.validate(), isNotNull); // partners cannot post app-wide offers
      expect(general.validate(isAdmin: true), isNull);
      expect(general.toJson()['target_id'], isNull);
      expect(const OfferInput(targetType: 'hotel', title: 'Deal', discountPercent: 10).validate(), contains('listing'));
      expect(const OfferInput(targetType: 'hotel', targetId: 1, title: 'Deal').validate(), contains('special price'));
      expect(const OfferInput(targetType: 'hotel', targetId: 1, title: 'Deal', discountPercent: 95).validate(), isNotNull);
      final input = OfferInput(
        targetType: 'tour',
        targetId: 5,
        title: ' Trek deal ',
        discountPercent: 15,
        validFrom: DateTime(2027, 6, 1),
        validTo: DateTime(2027, 5, 1),
      );
      expect(input.validate(), contains('before'));
      final j = input.toJson();
      expect(j['title'], 'Trek deal');
      expect(j['valid_from'], '2027-06-01');
      expect(j['target_type'], 'tour');
      expect(j['target_id'], 5);
    });
  });

  group('Car rentals', () {
    test('RentalCarModel.fromJson parses rent fields, owner and offers', () {
      final c = RentalCarModel.fromJson(_carJson());
      expect(c.makeModel, 'Toyota Land Cruiser');
      expect(c.seats, 7);
      expect(c.forRent, isTrue);
      expect(c.dailyRate, 15000);
      expect(c.fuelIncluded, isTrue);
      expect(c.features, ['4wd', 'roof_rack']);
      expect(c.ownerName, 'Ali Driver');
      expect(c.ownerBadges, ['verified']);
      expect(c.offers.length, 2);
      expect(c.bestOffer?.id, 3);
      expect(c.available, isTrue);
      expect(c.total, 45000);
      expect(c.driveLabel, 'With driver');
      expect(c.priceFor(3), 45000);
      expect(c.discountedPriceFor(3), 45000 * 0.85);
    });

    test('rentalDays counts both ends', () {
      expect(rentalDays(DateTime(2027, 1, 1), DateTime(2027, 1, 1)), 1);
      expect(rentalDays(DateTime(2027, 1, 1, 18), DateTime(2027, 1, 3, 9)), 3);
      expect(rentalDays(DateTime(2027, 1, 5), DateTime(2027, 1, 1)), 1);
    });

    test('RentalFilter builds the query and filters / sorts locally', () {
      final f = RentalFilter(city: 'skardu', withDriver: true, seats: 5, maxPrice: 20000, startDate: DateTime(2027, 3, 1), endDate: DateTime(2027, 3, 4));
      final q = f.toQuery();
      expect(q['city'], 'skardu');
      expect(q['with_driver'], true);
      expect(q['self_drive'], isNull);
      expect(q['start_date'], '2027-03-01');
      expect(q['end_date'], '2027-03-04');
      expect(f.days, 4);

      final cheap = RentalCarModel.fromJson({..._carJson(), 'id': 1, 'rent_per_day': 9000});
      final big = RentalCarModel.fromJson({..._carJson(), 'id': 2, 'seats': 12, 'rent_per_day': 19000});
      final tooDear = RentalCarModel.fromJson({..._carJson(), 'id': 3, 'rent_per_day': 30000});
      final elsewhere = RentalCarModel.fromJson({..._carJson(), 'id': 5, 'city': 'Gilgit'});
      final notForRent = RentalCarModel.fromJson({..._carJson(), 'id': 6, 'rent_per_day': null});
      final all = [big, tooDear, cheap, elsewhere, notForRent];
      expect(f.apply(all).map((c) => c.id), [1, 2]);
      expect(f.copyWith(sort: 'seats').apply(all).map((c) => c.id), [2, 1]);
      expect(f.copyWith(clearPrice: true).apply(all).map((c) => c.id), [1, 2, 3]);
      expect(f.copyWith(clearDates: true).days, isNull);
    });

    test('VehicleModel keeps rent fields and builds the API body', () {
      final v = VehicleModel.fromJson({..._carJson(), 'plate_number': 'GB-123', 'approval': 'pending'});
      expect(v.status, 'pending');
      expect(v.rentPerDay, 15000);
      expect(v.city, 'Skardu');
      final body = VehicleModel.body(v);
      expect(body['make_model'], 'Toyota Land Cruiser');
      expect(body['plate_number'], 'GB-123');
      expect(body['rent_per_day'], 15000);
      expect(body['features'], ['4wd', 'roof_rack']);
      expect(body.containsKey('owner_name'), isFalse);
    });
  });

  group('Hotel extras', () {
    test('HotelModel parses times, policies, meal plans, services and contacts', () {
      final h = HotelModel.fromJson({
        'id': 1,
        'name': 'Lake View',
        'lat': 35.3,
        'lng': 75.6,
        'check_in_time': '14:00',
        'check_out_time': '12:00',
        'policies': 'No smoking',
        'meal_plans': [
          {'name': 'Breakfast', 'price': 800},
          {'name': '', 'price': 1},
          {'name': 'Full board', 'price': '2500'},
        ],
        'extra_services': [
          {'name': 'Airport pickup', 'price': 3000},
        ],
        'whatsapp': '0300-1234567',
        'email': 'stay@lakeview.pk',
        'website': '',
      });
      expect(h.checkInTime, '14:00');
      expect(h.checkOutTime, '12:00');
      expect(h.policies, 'No smoking');
      expect(h.mealPlans.map((m) => m.name), ['Breakfast', 'Full board']);
      expect(h.mealPlans.last.price, 2500);
      expect(h.extraServices.single.price, 3000);
      expect(h.extras.length, 3);
      expect(h.whatsappUrl, 'https://wa.me/923001234567');
      expect(h.website, isNull);
      expect(h.hasExtraDetails, isTrue);
      final again = HotelModel.fromJson(h.toJson());
      expect(again.mealPlans.first.name, 'Breakfast');
      expect(again.extraServices.single.name, 'Airport pickup');
    });

    test('old hotels without the new fields still parse', () {
      final h = HotelModel.fromJson({'id': 2, 'name': 'Old Inn'});
      expect(h.extras, isEmpty);
      expect(h.whatsappUrl, isNull);
      expect(h.hasExtraDetails, isFalse);
      expect(HotelModel.fromJson({'id': 3, 'name': 'x', 'whatsapp': '+92 345 1112223'}).whatsappUrl, 'https://wa.me/923451112223');
    });
  });

  group('Bookings, places, admin', () {
    test('BookingModel reads rental and extras fields; params serialise them', () {
      final b = BookingModel.fromJson({
        'id': 9,
        'code': 'SKD-R1',
        'type': 'rental',
        'status': 'pending',
        'vehicle_id': 4,
        'start_date': '2027-03-01',
        'end_date': '2027-03-03',
        'offer_id': 3,
        'extras': [
          {'name': 'Breakfast', 'price': 800},
          'Bonfire',
        ],
        'amount': 45000,
        'discount': 6750,
      });
      expect(b.vehicleId, 4);
      expect(b.endDate, DateTime(2027, 3, 3));
      expect(b.offerId, 3);
      expect(b.extras.map((e) => e.name), ['Breakfast', 'Bonfire']);
      expect(b.extras.first.price, 800);
      expect(b.payable, 38250);

      final p = CreateBookingParams(
        type: 'rental',
        title: 'Rent',
        guests: 2,
        paymentMethod: 'cash',
        clientRef: 'ref-1',
        vehicleId: 4,
        startDate: DateTime(2027, 3, 1),
        endDate: DateTime(2027, 3, 3),
        offerId: 3,
      ).toJson();
      expect(p['vehicle_id'], 4);
      expect(p['end_date'], '2027-03-03');
      expect(p['offer_id'], 3);
      expect(p.containsKey('extras'), isFalse);
      final hotel = const CreateBookingParams(type: 'hotel', title: 'H', guests: 1, paymentMethod: 'cash', clientRef: 'r', extras: ['Breakfast']).toJson();
      expect(hotel['extras'], ['Breakfast']);
    });

    test('PlaceModel reads approval, address, entry fee and opening hours', () {
      final p = PlaceModel.fromJson({
        'id': 5,
        'name': 'Manthokha Waterfall',
        'category': 'waterfall',
        'lat': 35.1,
        'lng': 76.1,
        'approval': 'pending',
        'submitted_by_id': 2,
        'address': 'Kharmang',
        'entry_fee': 100,
        'opening_hours': '8am - 6pm',
      });
      expect(p.isPending, isTrue);
      expect(p.submittedById, 2);
      expect(p.entryFee, 100);
      expect(p.hasPracticalInfo, isTrue);
      expect(PlaceModel.fromJson(p.toJson()).openingHours, '8am - 6pm');
      expect(PlaceModel.fromJson({'id': 1, 'name': 'x', 'lat': 0, 'lng': 0}).approval, 'approved');
    });

    test('NewPlace validation and body', () {
      expect(const NewPlace(name: 'A', category: 'lake', lat: 1, lng: 1).validate(), isNotNull);
      expect(const NewPlace(name: 'Lake', category: 'lake').validate(), contains('pin'));
      expect(const NewPlace(name: 'Lake', category: 'lake', lat: 1, lng: 1, entryFee: -5).validate(), isNotNull);
      const ok = NewPlace(name: ' Sheosar Lake ', category: 'lake', lat: 35.0, lng: 75.2, address: ' ', photos: ['/u/a.jpg']);
      expect(ok.validate(), isNull);
      final j = ok.toJson();
      expect(j['name'], 'Sheosar Lake');
      expect(j['address'], isNull);
      expect(j['photos'], ['/u/a.jpg']);
      expect(NewPlace.categories, containsAll(['lake', 'viewpoint', 'waterfall', 'campsite', 'other']));
    });

    test('Admin entities pick sensible titles', () {
      expect(AdminItem.fromJson('routes', {'id': 1, 'from_name': 'Skardu', 'to_name': 'Deosai', 'fare': 12000}).title, 'Skardu → Deosai');
      final v = AdminItem.fromJson('vehicles', {'id': 2, 'make_model': 'Prado', 'type': 'jeep', 'plate_number': 'GB-1', 'rent_per_day': 9000, 'approval': 'pending'});
      expect(v.title, 'Prado');
      expect(v.status, 'pending');
      expect(v.subtitle, contains('Rs 9000/day'));
      final u = AdminItem.fromJson('users', {'id': 3, 'full_name': 'Sara', 'role': 'host', 'is_active': false});
      expect(u.status, 'blocked');
      final d = AdminDashboard.fromJson({
        'bookings_today': 2,
        'pending_hotels': 1,
        'pending_places': 3,
        'commission_revenue': 1500.5,
        'top_searches': [
          {'query': 'deosai', 'count': 9},
        ],
      });
      expect(d['pending_places'], 3);
      expect(d['missing'], 0);
      expect(d.pendingTotal, 4);
      expect(d.topSearches.single.key, 'deosai');
      final a = AdminAnalytics.fromJson({
        'by_month': [
          {'month': '2026-07', 'bookings': 4, 'gross': 1000},
        ],
        'by_type': {'hotel': 3, 'rental': 1},
        'top_cities': [
          ['Skardu', 5],
        ],
      });
      expect(a.byMonth.single.bookings, 4);
      expect(a.byType['rental'], 1);
      expect(a.topCities.single.key, 'Skardu');
    });
  });
}
