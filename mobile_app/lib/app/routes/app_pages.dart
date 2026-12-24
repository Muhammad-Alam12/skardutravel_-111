import 'package:get/get.dart';
import 'package:skardu_travel/features/admin/presentation/bindings/admin_binding.dart';
import 'package:skardu_travel/features/admin/presentation/pages/admin_approvals_page.dart';
import 'package:skardu_travel/features/admin/presentation/pages/admin_home_page.dart';
import 'package:skardu_travel/features/admin/presentation/pages/admin_manage_page.dart';
import 'package:skardu_travel/features/admin/presentation/pages/admin_ops_pages.dart';
import 'package:skardu_travel/features/admin/presentation/pages/admin_tools_pages.dart';
import 'package:skardu_travel/features/admin/presentation/pages/admin_users_page.dart';
import 'package:skardu_travel/features/auth/presentation/bindings/auth_binding.dart';
import 'package:skardu_travel/features/auth/presentation/pages/login_page.dart';
import 'package:skardu_travel/features/auth/presentation/pages/register_page.dart';
import 'package:skardu_travel/features/auth/presentation/pages/splash_page.dart';
import 'package:skardu_travel/features/bookings/presentation/bindings/bookings_binding.dart';
import 'package:skardu_travel/features/bookings/presentation/pages/booking_detail_page.dart';
import 'package:skardu_travel/features/bookings/presentation/pages/booking_form_page.dart';
import 'package:skardu_travel/features/extras/presentation/bindings/extras_binding.dart';
import 'package:skardu_travel/features/extras/presentation/pages/budget_page.dart';
import 'package:skardu_travel/features/extras/presentation/pages/emergency_page.dart';
import 'package:skardu_travel/features/extras/presentation/pages/events_page.dart';
import 'package:skardu_travel/features/extras/presentation/pages/fuel_stops_page.dart';
import 'package:skardu_travel/features/extras/presentation/pages/guides_page.dart';
import 'package:skardu_travel/features/extras/presentation/pages/lost_found_page.dart';
import 'package:skardu_travel/features/extras/presentation/pages/packing_page.dart';
import 'package:skardu_travel/features/extras/presentation/pages/phrasebook_page.dart';
import 'package:skardu_travel/features/extras/presentation/pages/trip_share_page.dart';
import 'package:skardu_travel/features/extras/presentation/pages/weather_page.dart';
import 'package:skardu_travel/features/explore/presentation/bindings/explore_binding.dart';
import 'package:skardu_travel/features/explore/presentation/pages/assistant_page.dart';
import 'package:skardu_travel/features/explore/presentation/pages/currency_page.dart';
import 'package:skardu_travel/features/explore/presentation/pages/flights_page.dart';
import 'package:skardu_travel/features/explore/presentation/pages/offline_pack_page.dart';
import 'package:skardu_travel/features/explore/presentation/pages/destination_detail_page.dart';
import 'package:skardu_travel/features/explore/presentation/pages/onboarding_page.dart';
import 'package:skardu_travel/features/explore/presentation/pages/smart_planner_page.dart';
import 'package:skardu_travel/features/home/presentation/bindings/shell_binding.dart';
import 'package:skardu_travel/features/home/presentation/pages/shell_page.dart';
import 'package:skardu_travel/features/hotels/presentation/bindings/hotels_binding.dart';
import 'package:skardu_travel/features/hotels/presentation/pages/hotel_detail_page.dart';
import 'package:skardu_travel/features/hotels/presentation/pages/hotel_list_page.dart';
import 'package:skardu_travel/features/map/presentation/bindings/map_binding.dart';
import 'package:skardu_travel/features/map/presentation/pages/offline_regions_page.dart';
import 'package:skardu_travel/features/messaging/presentation/bindings/messaging_binding.dart';
import 'package:skardu_travel/features/messaging/presentation/pages/chat_page.dart';
import 'package:skardu_travel/features/messaging/presentation/pages/conversations_page.dart';
import 'package:skardu_travel/features/messaging/presentation/pages/notifications_page.dart';
import 'package:skardu_travel/features/my_places/presentation/bindings/my_places_binding.dart';
import 'package:skardu_travel/features/my_places/presentation/pages/add_place_page.dart';
import 'package:skardu_travel/features/my_places/presentation/pages/my_places_page.dart';
import 'package:skardu_travel/features/offers/presentation/bindings/offers_binding.dart';
import 'package:skardu_travel/features/offers/presentation/pages/my_offers_page.dart';
import 'package:skardu_travel/features/offers/presentation/pages/offer_form_page.dart';
import 'package:skardu_travel/features/offers/presentation/pages/offers_page.dart';
import 'package:skardu_travel/features/partner/presentation/bindings/partner_binding.dart';
import 'package:skardu_travel/features/partner/presentation/pages/earnings_page.dart';
import 'package:skardu_travel/features/partner/presentation/pages/guide_tours_page.dart';
import 'package:skardu_travel/features/partner/presentation/pages/host_hotels_page.dart';
import 'package:skardu_travel/features/partner/presentation/pages/host_rooms_page.dart';
import 'package:skardu_travel/features/partner/presentation/pages/hotel_form_page.dart';
import 'package:skardu_travel/features/partner/presentation/pages/partner_bookings_page.dart';
import 'package:skardu_travel/features/partner/presentation/pages/partner_page.dart';
import 'package:skardu_travel/features/partner/presentation/pages/partner_reviews_page.dart';
import 'package:skardu_travel/features/partner/presentation/pages/room_calendar_page.dart';
import 'package:skardu_travel/features/partner/presentation/pages/scan_check_in_page.dart';
import 'package:skardu_travel/features/partner/presentation/pages/tour_form_page.dart';
import 'package:skardu_travel/features/places/presentation/bindings/places_binding.dart';
import 'package:skardu_travel/features/places/presentation/pages/place_detail_page.dart';
import 'package:skardu_travel/features/places/presentation/pages/trek_detail_page.dart';
import 'package:skardu_travel/features/places/presentation/pages/treks_page.dart';
import 'package:skardu_travel/features/planner/presentation/bindings/planner_binding.dart';
import 'package:skardu_travel/features/planner/presentation/pages/planner_detail_page.dart';
import 'package:skardu_travel/features/planner/presentation/pages/planner_page.dart';
import 'package:skardu_travel/features/profile/presentation/bindings/profile_binding.dart';
import 'package:skardu_travel/features/profile/presentation/pages/become_partner_page.dart';
import 'package:skardu_travel/features/profile/presentation/pages/edit_profile_page.dart';
import 'package:skardu_travel/features/profile/presentation/pages/favorites_page.dart';
import 'package:skardu_travel/features/rentals/presentation/bindings/rentals_binding.dart';
import 'package:skardu_travel/features/rentals/presentation/pages/rental_detail_page.dart';
import 'package:skardu_travel/features/rentals/presentation/pages/rentals_page.dart';
import 'package:skardu_travel/features/rentals/presentation/pages/vehicle_form_page.dart';
import 'package:skardu_travel/features/rides/presentation/bindings/rides_binding.dart';
import 'package:skardu_travel/features/rides/presentation/pages/create_ride_page.dart';
import 'package:skardu_travel/features/rides/presentation/pages/driver_page.dart';
import 'package:skardu_travel/features/rides/presentation/pages/ride_offers_page.dart';
import 'package:skardu_travel/features/rides/presentation/pages/rides_page.dart';
import 'package:skardu_travel/features/roads/presentation/bindings/roads_binding.dart';
import 'package:skardu_travel/features/roads/presentation/pages/roads_page.dart';
import 'package:skardu_travel/features/search/presentation/bindings/search_binding.dart';
import 'package:skardu_travel/features/search/presentation/pages/search_page.dart';
import 'package:skardu_travel/features/tours/presentation/bindings/tours_binding.dart';
import 'package:skardu_travel/features/tours/presentation/pages/tour_detail_page.dart';
import 'package:skardu_travel/features/tours/presentation/pages/tours_page.dart';

import 'app_routes.dart';

/// Route table: every page with the binding that creates its controller.
class AppPages {
  AppPages._();

  static final pages = <GetPage<dynamic>>[
    GetPage(name: Routes.splash, page: () => const SplashPage(), binding: SplashBinding()),
    GetPage(name: Routes.login, page: () => const LoginPage(), binding: AuthBinding()),
    GetPage(name: Routes.register, page: () => const RegisterPage(), binding: AuthBinding()),
    GetPage(name: Routes.shell, page: () => const ShellPage(), binding: ShellBinding()),

    // discovery
    GetPage(name: Routes.search, page: () => const SearchPage(), binding: SearchBinding()),
    GetPage(name: Routes.hotels, page: () => const HotelListPage(), binding: HotelListBinding()),
    GetPage(name: Routes.hotelDetail, page: () => const HotelDetailPage(), binding: HotelDetailBinding()),
    GetPage(name: Routes.tours, page: () => const ToursPage(), binding: ToursBinding()),
    GetPage(name: Routes.tourDetail, page: () => const TourDetailPage(), binding: TourDetailBinding()),
    GetPage(name: Routes.treks, page: () => const TreksPage(), binding: TreksBinding()),
    GetPage(name: Routes.trekDetail, page: () => const TrekDetailPage(), binding: TrekDetailBinding()),
    GetPage(name: Routes.placeDetail, page: () => const PlaceDetailPage(), binding: PlaceDetailBinding()),
    GetPage(name: Routes.roads, page: () => const RoadsPage(), binding: RoadsBinding()),
    GetPage(name: Routes.offlineRegions, page: () => const OfflineRegionsPage(), binding: OfflineRegionsBinding()),

    // rides
    GetPage(name: Routes.rides, page: () => const RidesPage(), binding: RidesBinding()),
    GetPage(name: Routes.createRide, page: () => const CreateRidePage(), binding: CreateRideBinding()),
    GetPage(name: Routes.rideOffers, page: () => const RideOffersPage(), binding: RideOffersBinding()),
    GetPage(name: Routes.driver, page: () => const DriverPage(), binding: DriverBinding()),

    // bookings & messaging
    GetPage(name: Routes.bookingForm, page: () => const BookingFormPage(), binding: BookingFormBinding()),
    GetPage(name: Routes.bookingDetail, page: () => const BookingDetailPage(), binding: BookingDetailBinding()),
    GetPage(name: Routes.chat, page: () => const ChatPage(), binding: ChatBinding()),
    GetPage(name: Routes.messages, page: () => const ConversationsPage(), binding: ConversationsBinding()),
    GetPage(name: Routes.notifications, page: () => const NotificationsPage(), binding: NotificationsBinding()),

    // profile
    GetPage(name: Routes.editProfile, page: () => const EditProfilePage(), binding: ProfileBinding()),
    GetPage(name: Routes.favorites, page: () => const FavoritesPage(), binding: FavoritesBinding()),
    GetPage(name: Routes.becomePartner, page: () => const BecomePartnerPage()),

    // partner
    GetPage(name: Routes.partner, page: () => const PartnerPage()),
    GetPage(name: Routes.hostHotels, page: () => const HostHotelsPage(), binding: HostHotelsBinding()),
    GetPage(name: Routes.hotelForm, page: () => const HotelFormPage(), binding: HostHotelsBinding()),
    GetPage(name: Routes.hostRooms, page: () => const HostRoomsPage(), binding: HostHotelsBinding()),
    GetPage(name: Routes.partnerReviews, page: () => const PartnerReviewsPage(), binding: PartnerReviewsBinding()),
    GetPage(name: Routes.roomCalendar, page: () => const RoomCalendarPage(), binding: RoomCalendarBinding()),
    GetPage(name: Routes.partnerBookings, page: () => const PartnerBookingsPage(), binding: PartnerBookingsBinding()),
    GetPage(name: Routes.scanCheckIn, page: () => const ScanCheckInPage(), binding: CheckInBinding()),
    GetPage(name: Routes.earnings, page: () => const EarningsPage(), binding: EarningsBinding()),
    GetPage(name: Routes.guideTours, page: () => const GuideToursPage(), binding: GuideToursBinding()),
    GetPage(name: Routes.tourForm, page: () => const TourFormPage(), binding: GuideToursBinding()),

    // explore & smart planning
    GetPage(name: Routes.onboarding, page: () => const OnboardingPage(), transition: Transition.fadeIn),
    GetPage(name: Routes.destination, page: () => const DestinationDetailPage()),
    GetPage(name: Routes.smartPlanner, page: () => const SmartPlannerPage(), binding: SmartPlannerBinding()),
    GetPage(name: Routes.currency, page: () => const CurrencyPage(), binding: CurrencyBinding()),
    GetPage(name: Routes.flights, page: () => const FlightsPage(), binding: FlightsBinding()),
    GetPage(name: Routes.assistant, page: () => const AssistantPage(), binding: AssistantBinding()),
    GetPage(name: Routes.offlinePack, page: () => const OfflinePackPage(), binding: OfflinePackBinding()),

    // travel tools
    GetPage(name: Routes.weather, page: () => const WeatherPage(), binding: WeatherBinding()),
    GetPage(name: Routes.emergency, page: () => const EmergencyPage(), binding: EmergencyBinding()),
    GetPage(name: Routes.tripShare, page: () => const TripSharePage(), binding: TripShareBinding()),
    GetPage(name: Routes.guides, page: () => const GuidesPage(), binding: GuidesBinding()),
    GetPage(name: Routes.guideDetail, page: () => const GuideDetailPage(), binding: GuideDetailBinding()),
    GetPage(name: Routes.planner, page: () => const PlannerPage(), binding: PlannerBinding()),
    GetPage(name: Routes.plannerDetail, page: () => const PlannerDetailPage(), binding: PlannerDetailBinding()),
    GetPage(name: Routes.budget, page: () => const BudgetPage(), binding: BudgetBinding()),
    GetPage(name: Routes.packing, page: () => const PackingPage(), binding: PackingBinding()),
    GetPage(name: Routes.fuelStops, page: () => const FuelStopsPage(), binding: FuelStopsBinding()),
    GetPage(name: Routes.events, page: () => const EventsPage(), binding: EventsBinding()),
    GetPage(name: Routes.phrasebook, page: () => const PhrasebookPage(), binding: PhrasebookBinding()),
    GetPage(name: Routes.lostFound, page: () => const LostFoundPage(), binding: LostFoundBinding()),

    // places added by travelers
    GetPage(name: Routes.addPlace, page: () => const AddPlacePage(), binding: AddPlaceBinding()),
    GetPage(name: Routes.myPlaces, page: () => const MyPlacesPage(), binding: MyPlacesBinding()),

    // offers & car rentals
    GetPage(name: Routes.offers, page: () => const OffersPage()),
    GetPage(name: Routes.myOffers, page: () => const MyOffersPage(), binding: MyOffersBinding()),
    GetPage(name: Routes.offerForm, page: () => const OfferFormPage(), binding: MyOffersBinding()),
    GetPage(name: Routes.rentals, page: () => const RentalsPage(), binding: RentalsBinding()),
    GetPage(name: Routes.rentalDetail, page: () => const RentalDetailPage(), binding: RentalDetailBinding()),
    GetPage(name: Routes.vehicleForm, page: () => const VehicleFormPage()),

    // admin panel
    GetPage(name: Routes.admin, page: () => const AdminHomePage(), binding: AdminBinding()),
    GetPage(name: Routes.adminApprovals, page: () => const AdminApprovalsPage(), binding: AdminBinding()),
    GetPage(name: Routes.adminManage, page: () => const AdminManagePage(), binding: AdminBinding()),
    GetPage(name: Routes.adminUsers, page: () => const AdminUsersPage(), binding: AdminBinding()),
    GetPage(name: Routes.adminPromo, page: () => const AdminPromoPage(), binding: AdminBinding()),
    GetPage(name: Routes.adminBroadcast, page: () => const AdminBroadcastPage(), binding: AdminBinding()),
    GetPage(name: Routes.adminAnalytics, page: () => const AdminAnalyticsPage(), binding: AdminBinding()),
    GetPage(name: Routes.adminContent, page: () => const AdminContentPage(), binding: AdminBinding()),
    GetPage(name: Routes.adminSos, page: () => const AdminSosPage(), binding: AdminBinding()),
    GetPage(name: Routes.adminDisputes, page: () => const AdminDisputesPage(), binding: AdminBinding()),
    GetPage(name: Routes.adminPayouts, page: () => const AdminPayoutsPage(), binding: AdminBinding()),
    GetPage(name: Routes.adminBookings, page: () => const AdminBookingsPage(), binding: AdminBinding()),
  ];
}
