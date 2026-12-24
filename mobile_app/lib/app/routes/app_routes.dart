/// Every named route in the app. Pages are wired in [AppPages].
abstract class Routes {
  Routes._();

  static const splash = '/';
  static const login = '/login';
  static const register = '/register';
  static const shell = '/home';
  static const onboarding = '/welcome';

  // explore & smart planning
  static const destination = '/destinations/detail';
  static const smartPlanner = '/tools/smart-planner';
  static const currency = '/tools/currency';
  static const flights = '/tools/flights';
  static const assistant = '/tools/assistant';
  static const offlinePack = '/tools/offline-pack';

  // discovery
  static const search = '/search';
  static const hotels = '/hotels';
  static const hotelDetail = '/hotels/detail';
  static const tours = '/tours';
  static const tourDetail = '/tours/detail';
  static const treks = '/treks';
  static const trekDetail = '/treks/detail';
  static const placeDetail = '/places/detail';
  static const roads = '/roads';
  static const offlineRegions = '/map/offline';

  // rides
  static const rides = '/rides';
  static const createRide = '/rides/new';
  static const rideOffers = '/rides/offers';
  static const driver = '/driver';

  // bookings & messaging
  static const bookingForm = '/bookings/new';
  static const bookingDetail = '/bookings/detail';
  static const chat = '/chat';
  static const messages = '/messages';
  static const notifications = '/notifications';

  // profile
  static const editProfile = '/profile/edit';
  static const favorites = '/profile/favorites';
  static const becomePartner = '/profile/partner-info';

  // partner area
  static const partner = '/partner';
  static const hostHotels = '/partner/hotels';
  static const hotelForm = '/partner/hotels/form';
  static const hostRooms = '/partner/hotels/rooms';
  static const roomCalendar = '/partner/hotels/rooms/calendar';
  static const partnerReviews = '/partner/reviews';
  static const partnerBookings = '/partner/bookings';
  static const scanCheckIn = '/partner/check-in';
  static const earnings = '/partner/earnings';
  static const guideTours = '/partner/tours';
  static const tourForm = '/partner/tours/form';

  // travel tools
  static const weather = '/tools/weather';
  static const emergency = '/tools/emergency';
  static const tripShare = '/tools/share';
  static const guides = '/tools/guides';
  static const guideDetail = '/tools/guides/detail';
  static const planner = '/tools/planner';
  static const plannerDetail = '/tools/planner/detail';
  static const budget = '/tools/budget';
  static const packing = '/tools/packing';
  static const fuelStops = '/tools/fuel';
  static const events = '/tools/events';
  static const phrasebook = '/tools/phrasebook';
  static const lostFound = '/tools/lost-found';

  // places added by travelers
  static const addPlace = '/places/add';
  static const myPlaces = '/places/mine';

  // offers & car rentals
  static const offers = '/offers';
  static const myOffers = '/partner/offers';
  static const offerForm = '/partner/offers/form';
  static const rentals = '/rentals';
  static const rentalDetail = '/rentals/detail';
  static const vehicleForm = '/partner/vehicles/form';

  // admin panel (admin / support only)
  static const admin = '/admin';
  static const adminApprovals = '/admin/approvals';
  static const adminManage = '/admin/manage';
  static const adminUsers = '/admin/users';
  static const adminPromo = '/admin/promo';
  static const adminBroadcast = '/admin/broadcast';
  static const adminAnalytics = '/admin/analytics';
  static const adminContent = '/admin/content';
  static const adminSos = '/admin/sos';
  static const adminDisputes = '/admin/disputes';
  static const adminPayouts = '/admin/payouts';
  static const adminBookings = '/admin/bookings';
}
