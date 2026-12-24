import 'package:get/get.dart';
import 'package:skardu_travel/core/weather/direct_weather.dart';
import 'package:skardu_travel/core/notifications/notification_service.dart';
import 'package:skardu_travel/features/explore/data/datasources/explore_remote_data_source.dart';
import 'package:skardu_travel/features/explore/data/repositories/explore_repository_impl.dart';
import 'package:skardu_travel/features/explore/domain/repositories/explore_repository.dart';
import 'package:skardu_travel/app/flavor.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/core/network/api_client.dart';
import 'package:skardu_travel/core/network/network_info.dart';
import 'package:skardu_travel/core/network/realtime_service.dart';
import 'package:skardu_travel/core/offline/offline_queue.dart';
import 'package:skardu_travel/core/storage/local_storage.dart';
import 'package:skardu_travel/features/admin/data/datasources/admin_remote_data_source.dart';
import 'package:skardu_travel/features/admin/data/repositories/admin_repository_impl.dart';
import 'package:skardu_travel/features/admin/domain/repositories/admin_repository.dart';
import 'package:skardu_travel/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:skardu_travel/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:skardu_travel/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:skardu_travel/features/auth/domain/repositories/auth_repository.dart';
import 'package:skardu_travel/features/auth/presentation/controllers/session_controller.dart';
import 'package:skardu_travel/features/bookings/data/datasources/bookings_remote_data_source.dart';
import 'package:skardu_travel/features/bookings/data/repositories/bookings_repository_impl.dart';
import 'package:skardu_travel/features/bookings/domain/repositories/bookings_repository.dart';
import 'package:skardu_travel/features/extras/data/datasources/extras_remote_data_source.dart';
import 'package:skardu_travel/features/extras/data/repositories/extras_repository_impl.dart';
import 'package:skardu_travel/features/extras/domain/repositories/extras_repository.dart';
import 'package:skardu_travel/features/feedback/data/datasources/feedback_remote_data_source.dart';
import 'package:skardu_travel/features/feedback/data/repositories/feedback_repository_impl.dart';
import 'package:skardu_travel/features/feedback/domain/repositories/feedback_repository.dart';
import 'package:skardu_travel/features/hotels/data/datasources/hotels_remote_data_source.dart';
import 'package:skardu_travel/features/hotels/data/repositories/hotels_repository_impl.dart';
import 'package:skardu_travel/features/hotels/domain/repositories/hotels_repository.dart';
import 'package:skardu_travel/features/map/data/datasources/map_remote_data_source.dart';
import 'package:skardu_travel/features/map/data/datasources/sync_local_data_source.dart';
import 'package:skardu_travel/features/map/data/repositories/map_repository_impl.dart';
import 'package:skardu_travel/features/map/domain/repositories/map_repository.dart';
import 'package:skardu_travel/features/messaging/data/datasources/messaging_remote_data_source.dart';
import 'package:skardu_travel/features/messaging/data/repositories/messaging_repository_impl.dart';
import 'package:skardu_travel/features/messaging/domain/repositories/messaging_repository.dart';
import 'package:skardu_travel/features/my_places/data/datasources/my_places_remote_data_source.dart';
import 'package:skardu_travel/features/my_places/data/repositories/my_places_repository_impl.dart';
import 'package:skardu_travel/features/my_places/domain/repositories/my_places_repository.dart';
import 'package:skardu_travel/features/offers/data/datasources/offers_remote_data_source.dart';
import 'package:skardu_travel/features/offers/data/repositories/offers_repository_impl.dart';
import 'package:skardu_travel/features/offers/domain/repositories/offers_repository.dart';
import 'package:skardu_travel/features/offers/domain/usecases/offer_usecases.dart';
import 'package:skardu_travel/features/offers/presentation/controllers/offers_store.dart';
import 'package:skardu_travel/features/partner/data/datasources/partner_remote_data_source.dart';
import 'package:skardu_travel/features/partner/data/repositories/partner_repository_impl.dart';
import 'package:skardu_travel/features/partner/domain/repositories/partner_repository.dart';
import 'package:skardu_travel/features/places/data/datasources/places_remote_data_source.dart';
import 'package:skardu_travel/features/places/data/repositories/places_repository_impl.dart';
import 'package:skardu_travel/features/places/domain/repositories/places_repository.dart';
import 'package:skardu_travel/features/planner/data/datasources/planner_remote_data_source.dart';
import 'package:skardu_travel/features/planner/data/repositories/planner_repository_impl.dart';
import 'package:skardu_travel/features/planner/domain/repositories/planner_repository.dart';
import 'package:skardu_travel/features/rentals/data/datasources/rentals_remote_data_source.dart';
import 'package:skardu_travel/features/rentals/data/repositories/rentals_repository_impl.dart';
import 'package:skardu_travel/features/rentals/domain/repositories/rentals_repository.dart';
import 'package:skardu_travel/features/rides/data/datasources/rides_remote_data_source.dart';
import 'package:skardu_travel/features/rides/data/repositories/rides_repository_impl.dart';
import 'package:skardu_travel/features/rides/domain/repositories/rides_repository.dart';
import 'package:skardu_travel/features/roads/data/datasources/roads_remote_data_source.dart';
import 'package:skardu_travel/features/roads/data/repositories/roads_repository_impl.dart';
import 'package:skardu_travel/features/roads/domain/repositories/roads_repository.dart';
import 'package:skardu_travel/features/search/data/datasources/search_remote_data_source.dart';
import 'package:skardu_travel/features/search/data/repositories/search_repository_impl.dart';
import 'package:skardu_travel/features/search/domain/repositories/search_repository.dart';
import 'package:skardu_travel/features/tours/data/datasources/tours_remote_data_source.dart';
import 'package:skardu_travel/features/tours/data/repositories/tours_repository_impl.dart';
import 'package:skardu_travel/features/tours/domain/repositories/tours_repository.dart';

/// App-wide singletons: core services first, then one repository per feature.
/// Controllers are created per page by the feature bindings.
class InitialBinding extends Bindings {
  @override
  void dependencies() {
    // ---- core
    final storage = Get.put(LocalStorage(), permanent: true);
    final network = Get.put(NetworkInfoImpl(), permanent: true);
    Get.put<NetworkInfo>(network, permanent: true);
    final api = Get.put(
      ApiClient(storage, onUnauthorized: () {
        if (Get.isRegistered<SessionController>()) Get.find<SessionController>().onUnauthorized();
      }),
      permanent: true,
    );
    final queue = Get.put(OfflineQueueService(storage, api, network), permanent: true);
    final realtime = Get.put(RealtimeService(storage), permanent: true);
    // something changed on the server (new booking, message, approval...): cached reads are stale now
    realtime.events.listen((_) => api.cache.invalidate());
    Get.put(NotificationService(realtime, api, storage), permanent: true).init();
    final sync = Get.put(SyncLocalDataSource(storage), permanent: true);

    // ---- repositories
    final auth = Get.put<AuthRepository>(
      AuthRepositoryImpl(AuthRemoteDataSourceImpl(api), AuthLocalDataSourceImpl(storage)),
      permanent: true,
    );
    final session = Get.put(SessionController(auth), permanent: true);
    if (AppFlavor.isAdmin) {
      // staff app: dashboard is home, only admin / support may sign in
      session
        ..homeRoute = Routes.admin
        ..canUse = ((u) => AppFlavor.adminRoles.contains(u.role))
        ..deniedMessage = 'This account is not an admin';
    }
    // weather straight from Open-Meteo on the phone, our API as the fallback
    final directWeather = DirectWeather();
    Get.put<HotelsRepository>(HotelsRepositoryImpl(HotelsRemoteDataSourceImpl(api), storage), permanent: true);
    Get.put<BookingsRepository>(
        BookingsRepositoryImpl(BookingsRemoteDataSourceImpl(api), api, network, queue), permanent: true);
    Get.put<RidesRepository>(RidesRepositoryImpl(RidesRemoteDataSourceImpl(api)), permanent: true);
    Get.put<ToursRepository>(ToursRepositoryImpl(ToursRemoteDataSourceImpl(api), storage), permanent: true);
    Get.put<RoadsRepository>(RoadsRepositoryImpl(RoadsRemoteDataSourceImpl(api), storage), permanent: true);
    Get.put<PlacesRepository>(PlacesRepositoryImpl(PlacesRemoteDataSourceImpl(api), storage), permanent: true);
    Get.put<MapRepository>(MapRepositoryImpl(MapRemoteDataSourceImpl(api), sync), permanent: true);
    Get.put<FeedbackRepository>(FeedbackRepositoryImpl(FeedbackRemoteDataSourceImpl(api)), permanent: true);
    Get.put<ExtrasRepository>(ExtrasRepositoryImpl(ExtrasRemoteDataSource(api), api, storage, direct: directWeather), permanent: true);
    Get.put<SearchRepository>(SearchRepositoryImpl(SearchRemoteDataSource(api), sync, storage), permanent: true);
    Get.put<MessagingRepository>(MessagingRepositoryImpl(MessagingRemoteDataSource(api), queue), permanent: true);
    Get.put<PlannerRepository>(PlannerRepositoryImpl(PlannerRemoteDataSource(api), storage), permanent: true);
    Get.put<PartnerRepository>(PartnerRepositoryImpl(PartnerRemoteDataSource(api), storage), permanent: true);
    Get.put<MyPlacesRepository>(MyPlacesRepositoryImpl(MyPlacesRemoteDataSource(api)), permanent: true);
    final offers = Get.put<OffersRepository>(OffersRepositoryImpl(OffersRemoteDataSource(api)), permanent: true);
    Get.put<RentalsRepository>(RentalsRepositoryImpl(RentalsRemoteDataSource(api)), permanent: true);
    Get.put<ExploreRepository>(ExploreRepositoryImpl(ExploreRemoteDataSource(api), storage, direct: directWeather), permanent: true);
    Get.put<AdminRepository>(AdminRepositoryImpl(AdminRemoteDataSource(api)), permanent: true);

    // app-wide cache of live offers (badges on cards, home strip)
    Get.put(OffersStore(GetLiveOffers(offers)), permanent: true);
  }
}
