import 'package:get/get.dart';
import 'package:skardu_travel/core/usecase/usecase.dart';
import 'package:skardu_travel/features/auth/presentation/controllers/session_controller.dart';
import 'package:skardu_travel/core/widgets/snack.dart';

import '../../domain/entities/explore_entities.dart';
import '../../domain/usecases/explore_usecases.dart';

/// Destination cards on the home tab (cached for offline use).
class DestinationsController extends GetxController {
  DestinationsController(this._get);
  final GetDestinations _get;

  final items = <Destination>[].obs;
  final loading = false.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    loading.value = true;
    final r = await _get(null);
    r.fold((_) {}, items.assignAll);
    loading.value = false;
  }
}

/// Smart planner: the traveller picks days, regions, month, interests and pace; the server builds the plan.
class SmartPlannerController extends GetxController {
  SmartPlannerController(this._suggest, this._save);
  final SuggestItinerary _suggest;
  final SaveItinerary _save;

  static const regionOptions = <String, String>{
    'skardu': 'Skardu',
    'astore-deosai': 'Deosai',
    'fairy-meadows': 'Fairy Meadows',
    'gilgit': 'Gilgit',
    'hunza-nagar': 'Hunza',
    'ghizer': 'Ghizer',
  };
  static const interestOptions = <String, String>{
    'lakes': 'Lakes',
    'history': 'Forts & history',
    'views': 'Viewpoints',
    'nature': 'Meadows & nature',
    'adventure': 'Adventure',
    'food_shopping': 'Food & shopping',
  };
  static const paces = ['relaxed', 'balanced', 'packed'];
  static const hotelLevels = ['budget', 'mid', 'luxury'];

  final days = 5.obs;
  final people = 2.obs;
  final regions = <String>{'skardu'}.obs;
  final interests = <String>{'lakes', 'history'}.obs;
  final pace = 'balanced'.obs;
  final hotelLevel = 'mid'.obs;
  final startDate = Rxn<DateTime>();
  final month = DateTime.now().month.obs;

  final plan = Rxn<ItineraryPlan>();
  final loading = false.obs;
  final saving = false.obs;
  final error = RxnString();

  @override
  void onInit() {
    super.onInit();
    final a = Get.arguments;
    if (a is String && regionOptions.containsKey(a)) regions.assignAll({a});
  }

  void toggleRegion(String slug) {
    if (regions.contains(slug)) {
      if (regions.length > 1) regions.remove(slug);
    } else {
      regions.add(slug);
    }
  }

  void toggleInterest(String key) => interests.contains(key) ? interests.remove(key) : interests.add(key);

  void setStart(DateTime? d) {
    startDate.value = d;
    if (d != null) month.value = d.month;
  }

  PlanRequest get request => PlanRequest(
        days: days.value,
        regions: regions.toList(),
        month: month.value,
        interests: interests.toList(),
        pace: pace.value,
        people: people.value,
        hotelLevel: hotelLevel.value,
        startDate: startDate.value,
      );

  Future<void> generate() async {
    loading.value = true;
    error.value = null;
    final r = await _suggest(request);
    r.fold((f) => error.value = f.message, (p) => plan.value = p);
    loading.value = false;
  }

  /// Returns the new trip id, or null when it could not be saved.
  Future<int?> save() async {
    if (!Get.isRegistered<SessionController>() || !Get.find<SessionController>().isLoggedIn) {
      Snack.info('Log in to save trips');
      return null;
    }
    saving.value = true;
    final r = await _save(request);
    saving.value = false;
    return r.fold((f) {
      Snack.error(f.message);
      return null;
    }, (id) {
      Snack.ok('Saved to your trip planner');
      return id;
    });
  }
}

/// Currency converter (PKR and the currencies visitors bring). Rates are cached for offline use.
class CurrencyController extends GetxController {
  CurrencyController(this._rates);
  final GetFxRates _rates;

  static const currencies = ['PKR', 'USD', 'EUR', 'GBP', 'CNY', 'AED', 'SAR', 'INR', 'JPY', 'CAD', 'AUD'];

  final rates = Rxn<FxRates>();
  final amount = 100.0.obs;
  final from = 'USD'.obs;
  final to = 'PKR'.obs;
  final loading = false.obs;
  final error = RxnString();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    loading.value = true;
    error.value = null;
    final r = await _rates('USD');
    r.fold((f) => error.value = f.message, (x) => rates.value = x);
    loading.value = false;
  }

  void swap() {
    final f = from.value;
    from.value = to.value;
    to.value = f;
  }

  double get result => rates.value?.convert(amount.value, from.value, to.value) ?? 0;
}

/// Morning flying weather at Skardu, Gilgit and Islamabad (chance of weather delays).
class FlightsController extends GetxController {
  FlightsController(this._get);
  final GetFlightConditions _get;

  final data = Rxn<FlightConditions>();
  final loading = false.obs;
  final error = RxnString();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    loading.value = true;
    error.value = null;
    final r = await _get(const NoParams());
    r.fold((f) => error.value = f.message, (d) => data.value = d);
    loading.value = false;
  }

  AirportOutlook? get skardu => data.value?.airports.firstWhereOrNull((a) => a.code == 'KDU' && !a.unavailable);
}

class ChatLine {
  final bool fromUser;
  final String text;
  final List<AssistantAction> actions;
  const ChatLine(this.fromUser, this.text, [this.actions = const []]);
}

/// "Ask Skardu": a travel assistant that answers from the app's own data (plans, roads, flights, permits, guides).
class AssistantController extends GetxController {
  AssistantController(this._ask);
  final AskAssistant _ask;

  static const suggestions = [
    'Plan 5 days in Skardu and Hunza in October',
    'Will my Skardu flight be delayed?',
    'Do I need a permit for K2 base camp?',
    'Is Babusar Pass open?',
    'Hotels in Hunza',
    'Which SIM works in Skardu?',
  ];

  final lines = <ChatLine>[].obs;
  final thinking = false.obs;

  @override
  void onInit() {
    super.onInit();
    lines.add(ChatLine(false, 'assistant_hello'.tr));
  }

  Future<void> send(String text) async {
    final q = text.trim();
    if (q.isEmpty || thinking.value) return;
    lines.add(ChatLine(true, q));
    thinking.value = true;
    final r = await _ask(q);
    thinking.value = false;
    r.fold(
      (f) => lines.add(ChatLine(false, 'assistant_offline'.tr)),
      (a) => lines.add(ChatLine(false, a.reply, a.actions)),
    );
  }
}
