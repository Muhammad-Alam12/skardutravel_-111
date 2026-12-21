import 'package:get/get.dart';
import 'package:skardu_travel/features/admin/domain/repositories/admin_repository.dart';
import 'package:skardu_travel/features/auth/presentation/controllers/session_controller.dart';
import 'package:skardu_travel/features/hotels/domain/repositories/hotels_repository.dart';
import 'package:skardu_travel/features/rides/domain/repositories/rides_repository.dart';
import 'package:skardu_travel/features/tours/domain/repositories/tours_repository.dart';

import '../../domain/entities/offer.dart';
import '../../domain/repositories/offers_repository.dart';
import '../../domain/usecases/offer_usecases.dart';
import '../controllers/my_offers_controller.dart';

class MyOffersBinding extends Bindings {
  @override
  void dependencies() {
    final repo = Get.find<OffersRepository>();
    final role = Get.isRegistered<SessionController>() ? Get.find<SessionController>().role : 'user';
    final admin = role == 'admin';
    Get.lazyPut(
      () => MyOffersController(GetMyOffers(repo), SaveOffer(repo), DeleteOffer(repo), admin ? _adminTargets : _ownTargets,
          isAdmin: admin),
      fenix: true,
    );
  }

  /// A partner's own hotels, vehicles and tours.
  static Future<List<OfferTarget>> _ownTargets(String type) async {
    switch (type) {
      case 'hotel':
        final r = await Get.find<HotelsRepository>().myHotels();
        return (r.dataOrNull ?? const []).map((h) => OfferTarget('hotel', h.id, h.name)).toList();
      case 'vehicle':
        final r = await Get.find<RidesRepository>().vehicles();
        return (r.dataOrNull ?? const []).map((v) => OfferTarget('vehicle', v.id, v.makeModel)).toList();
      case 'tour':
        final r = await Get.find<ToursRepository>().myTours();
        return (r.dataOrNull ?? const []).map((t) => OfferTarget('tour', t.id, t.title)).toList();
    }
    return const [];
  }

  /// Admin may attach offers to any listing.
  static Future<List<OfferTarget>> _adminTargets(String type) async {
    const kinds = {'hotel': 'hotels', 'vehicle': 'vehicles', 'tour': 'tours'};
    final kind = kinds[type];
    if (kind == null || !Get.isRegistered<AdminRepository>()) return const [];
    final r = await Get.find<AdminRepository>().list(kind);
    return (r.dataOrNull ?? const []).map((i) => OfferTarget(type, i.id, i.title)).toList();
  }
}

