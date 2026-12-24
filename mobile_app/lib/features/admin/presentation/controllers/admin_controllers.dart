import 'dart:io';

import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:skardu_travel/core/network/api_client.dart';
import 'package:skardu_travel/core/usecase/usecase.dart';
import 'package:skardu_travel/core/utils/result.dart';
import 'package:skardu_travel/core/widgets/snack.dart';
import 'package:skardu_travel/features/bookings/domain/entities/booking.dart';
import 'package:skardu_travel/features/partner/presentation/controllers/editors.dart';
import 'package:skardu_travel/features/tours/domain/entities/tour.dart';
import 'package:skardu_travel/features/tours/domain/repositories/tours_repository.dart';

import '../../domain/entities/admin_entities.dart';
import '../../domain/repositories/admin_repository.dart';
import '../../domain/usecases/admin_usecases.dart';

/// Runs [call]; shows the failure or [ok] and returns whether it worked.
Future<bool> _run(Future<Result<dynamic>> call, {String? ok}) async {
  final r = await call;
  return r.fold((f) {
    Snack.error(f.message);
    return false;
  }, (_) {
    if (ok != null) Snack.ok(ok);
    return true;
  });
}

/// Dashboard numbers and analytics.
class AdminDashboardController extends GetxController {
  AdminDashboardController(this._dashboard, this._repo);
  final GetAdminDashboard _dashboard;
  final AdminRepository _repo;

  final dashboard = Rxn<AdminDashboard>();
  final analytics = Rxn<AdminAnalytics>();
  final loading = false.obs;
  final error = RxnString();

  /// The first few items waiting for approval (hotels, tours, vehicles, places), for the dashboard list.
  final pending = <AdminItem>[].obs;
  final pendingLoading = false.obs;
  static const previewKinds = ['hotels', 'tours', 'vehicles', 'places'];

  @override
  void onInit() {
    super.onInit();
    load();
  }

  /// Numbers first (so the tiles show fast), then the chart data and the approvals preview.
  Future<void> load() async {
    loading.value = true;
    error.value = null;
    final r = await _dashboard(const NoParams());
    loading.value = false;
    r.fold((f) => error.value = f.message, (d) => dashboard.value = d);
    await Future.wait([loadAnalytics(), loadPending()]);
  }

  Future<void> loadPending() async {
    pendingLoading.value = true;
    final results = await Future.wait(previewKinds.map(_repo.pending));
    pendingLoading.value = false;
    pending.assignAll(results.expand((r) => r.dataOrNull ?? const <AdminItem>[]).take(6));
  }

  /// Approves or rejects one item of the preview list and refreshes the counters.
  Future<void> decide(AdminItem item, {required bool approve}) async {
    final ok = await _run(_repo.decide(item.kind, item.id, approve ? 'approved' : 'rejected'),
        ok: approve ? 'Approved' : 'Rejected');
    if (ok) {
      pending.removeWhere((i) => i.kind == item.kind && i.id == item.id);
      final r = await _dashboard(const NoParams());
      r.fold((_) {}, (d) => dashboard.value = d);
    }
  }

  /// Bookings per day for the last [n] days (oldest first), from the analytics.
  List<({String day, int bookings, double gross})> lastDays(int n) {
    final days = analytics.value?.byDay ?? const [];
    return days.length <= n ? days : days.sublist(days.length - n);
  }

  Future<void> loadAnalytics() async {
    final r = await _repo.analytics();
    r.fold((f) => error.value ??= f.message, (a) => analytics.value = a);
  }
}

/// Approval queues, one tab per kind.
class AdminApprovalsController extends GetxController {
  AdminApprovalsController(this._repo, this._decide);
  final AdminRepository _repo;
  final DecidePending _decide;

  final items = <String, List<AdminItem>>{}.obs;
  final loading = <String>{}.obs;
  final error = RxnString();

  @override
  void onInit() {
    super.onInit();
    load(AdminKinds.approvals.first);
  }

  Future<void> load(String kind) async {
    loading.add(kind);
    final r = await _repo.pending(kind);
    loading.remove(kind);
    r.fold((f) => error.value = f.message, (l) => items[kind] = l);
  }

  Future<void> decide(AdminItem item, {required bool approve}) async {
    final ok = await _run(_decide(DecisionParams(item.kind, item.id, approve: approve)), ok: approve ? 'Approved' : 'Rejected');
    if (ok) items[item.kind] = [...?items[item.kind]]..removeWhere((i) => i.id == item.id);
  }
}

/// Manage every listing: search, delete, create and edit.
class AdminManageController extends GetxController {
  AdminManageController(this._repo);
  final AdminRepository _repo;

  final kind = AdminKinds.managed.first.obs;
  final query = ''.obs;
  final items = <AdminItem>[].obs;
  final loading = false.obs;
  final error = RxnString();

  @override
  void onInit() {
    super.onInit();
    // the admin app's drawer opens this page on a given kind (hotels, rooms, vehicles...)
    final a = Get.arguments;
    if (a is String && AdminKinds.managed.contains(a)) kind.value = a;
    load();
    debounce<String>(query, (_) => load(), time: const Duration(milliseconds: 400));
  }

  void setKind(String k) {
    kind.value = k;
    load();
  }

  Future<void> load() async {
    loading.value = true;
    error.value = null;
    final r = await _repo.list(kind.value, q: query.value.trim());
    loading.value = false;
    r.fold((f) => error.value = f.message, items.assignAll);
  }

  Future<void> delete(AdminItem item) async {
    if (await _run(_repo.delete(item.kind, item.id), ok: 'Deleted')) items.remove(item);
  }

  Future<bool> saveVehicle(Map<String, dynamic> body, {int? id}) async {
    final ok = await _run(_repo.saveVehicle(body, id: id), ok: 'Vehicle saved');
    if (ok) load();
    return ok;
  }

  /// Vehicles to pick from when adding a fixed route.
  Future<List<AdminItem>> vehiclesForRoutes() async => (await _repo.list('vehicles')).dataOrNull ?? const [];

  Future<bool> createRoute(Map<String, dynamic> body) async {
    final ok = await _run(_repo.createRoute(body), ok: 'Route added');
    if (ok) load();
    return ok;
  }

  Future<bool> addRoom(int hotelId, Map<String, dynamic> body) async {
    final ok = await _run(_repo.addRoom(hotelId, body), ok: 'Room added');
    if (ok && kind.value == 'rooms') load();
    return ok;
  }

  Future<bool> updateRoom(int roomId, Map<String, dynamic> body) async {
    final ok = await _run(_repo.updateRoom(roomId, body), ok: 'Room updated');
    if (ok) load();
    return ok;
  }

  Future<bool> updatePlace(int id, Map<String, dynamic> body) async {
    final ok = await _run(_repo.updatePlace(id, body), ok: 'Place updated');
    if (ok) load();
    return ok;
  }
}

/// The admin side of the shared hotel form.
class AdminHotelEditor extends GetxController implements HotelEditor {
  AdminHotelEditor(this._repo, this._api);
  final AdminRepository _repo;
  final ApiClient _api;

  @override
  final saving = false.obs;

  @override
  bool get isAdmin => true;

  @override
  Future<String?> uploadPhoto() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 70, maxWidth: 1600);
    if (x == null) return null;
    try {
      return await _api.upload(File(x.path));
    } catch (_) {
      Snack.error('Photo upload failed');
      return null;
    }
  }

  @override
  Future<bool> saveHotel(Map<String, dynamic> body, {int? id}) async {
    saving.value = true;
    final ok = await _run(_repo.saveHotel(body, id: id), ok: id == null ? 'Hotel created' : 'Hotel updated');
    saving.value = false;
    if (ok && Get.isRegistered<AdminManageController>()) Get.find<AdminManageController>().load();
    return ok;
  }
}

/// The admin side of the shared tour form.
class AdminTourEditor extends GetxController implements TourEditor {
  AdminTourEditor(this._repo, this._tours);
  final AdminRepository _repo;
  final ToursRepository _tours;

  @override
  final saving = false.obs;
  @override
  final treks = <Trek>[].obs;

  @override
  bool get isAdmin => true;

  @override
  void onInit() {
    super.onInit();
    _tours.treks().then((r) => r.fold((_) {}, treks.assignAll));
  }

  @override
  Future<bool> save(Map<String, dynamic> body, {int? id}) async {
    saving.value = true;
    final ok = await _run(_repo.saveTour(body, id: id), ok: id == null ? 'Tour created' : 'Tour updated');
    saving.value = false;
    if (ok && Get.isRegistered<AdminManageController>()) Get.find<AdminManageController>().load();
    return ok;
  }
}

/// Users: search, change role / verification / block, create and delete.
class AdminUsersController extends GetxController {
  AdminUsersController(this._repo);
  final AdminRepository _repo;

  final users = <AdminItem>[].obs;
  final query = ''.obs;
  final role = RxnString();
  final loading = false.obs;
  final error = RxnString();

  @override
  void onInit() {
    super.onInit();
    load();
    debounce<String>(query, (_) => load(), time: const Duration(milliseconds: 400));
  }

  void setRole(String? r) {
    role.value = r;
    load();
  }

  Future<void> load() async {
    loading.value = true;
    error.value = null;
    final r = await _repo.users(q: query.value.trim(), role: role.value);
    loading.value = false;
    r.fold((f) => error.value = f.message, users.assignAll);
  }

  Future<bool> updateUser(AdminItem u, Map<String, dynamic> body) async {
    final r = await _repo.updateUser(u.id, body);
    return r.fold((f) {
      Snack.error(f.message);
      return false;
    }, (nu) {
      final i = users.indexWhere((x) => x.id == u.id);
      if (i >= 0) users[i] = nu;
      Snack.ok('User updated');
      return true;
    });
  }

  Future<bool> create(Map<String, dynamic> body) async {
    final r = await _repo.createUser(body);
    return r.fold((f) {
      Snack.error(f.message);
      return false;
    }, (u) {
      users.insert(0, u);
      Snack.ok('User created');
      return true;
    });
  }

  Future<void> delete(AdminItem u) async {
    if (await _run(_repo.deleteUser(u.id), ok: 'User blocked and listings hidden')) load();
  }
}

/// Promo codes, broadcast notifications, events and info guides.
class AdminToolsController extends GetxController {
  AdminToolsController(this._repo, this._broadcast);
  final AdminRepository _repo;
  final SendBroadcast _broadcast;

  final promos = <PromoCodeInfo>[].obs;
  final loading = false.obs;
  final sending = false.obs;
  final error = RxnString();

  Future<void> loadPromos() async {
    loading.value = true;
    final r = await _repo.promos();
    loading.value = false;
    r.fold((f) => error.value = f.message, promos.assignAll);
  }

  Future<bool> createPromo(Map<String, dynamic> body) async {
    final ok = await _run(_repo.createPromo(body), ok: 'Promo code created');
    if (ok) loadPromos();
    return ok;
  }

  /// Returns the number notified, or null when it failed.
  Future<int?> broadcast(String title, String body, {String? role}) async {
    sending.value = true;
    final r = await _broadcast(BroadcastParams(title, body, role: role));
    sending.value = false;
    return r.fold((f) {
      Snack.error(f.message);
      return null;
    }, (n) {
      Snack.ok('Sent to $n user(s)');
      return n;
    });
  }

  Future<bool> createEvent(Map<String, dynamic> body) => _run(_repo.createEvent(body), ok: 'Event created');
  Future<bool> createGuide(Map<String, dynamic> body) => _run(_repo.createGuide(body), ok: 'Guide published');
}

/// Safety & money: SOS alerts, disputes, partner payouts and every booking.
class AdminOpsController extends GetxController {
  AdminOpsController(this._repo);
  final AdminRepository _repo;

  final sos = <SosAlertInfo>[].obs;
  final disputes = <DisputeInfo>[].obs;
  final payouts = <PayoutRow>[].obs;
  final bookings = <Booking>[].obs;
  final bookingStatus = RxnString();
  final loading = <String>{}.obs;
  final errors = <String, String>{}.obs;

  static const bookingStatuses = ['pending', 'confirmed', 'checked_in', 'completed', 'cancelled', 'rejected'];

  int get openSos => sos.where((a) => a.isOpen).length;
  int get openDisputes => disputes.where((d) => d.isOpen).length;
  double get totalOwed => payouts.fold<double>(0, (a, p) => a + p.net);

  @override
  void onInit() {
    super.onInit();
    loadAll();
  }

  Future<void> loadAll() => Future.wait([loadSos(), loadDisputes(), loadPayouts(), loadBookings()]);

  Future<void> _load<T>(String key, Future<Result<List<T>>> call, RxList<T> into) async {
    loading.add(key);
    final r = await call;
    loading.remove(key);
    r.fold((f) => errors[key] = f.message, (l) {
      errors.remove(key);
      into.assignAll(l);
    });
  }

  Future<void> loadSos() => _load('sos', _repo.sosAlerts(), sos);
  Future<void> loadDisputes() => _load('disputes', _repo.disputes(), disputes);
  Future<void> loadPayouts() => _load('payouts', _repo.payouts(), payouts);
  Future<void> loadBookings() => _load('bookings', _repo.bookings(status: bookingStatus.value), bookings);

  void filterBookings(String? status) {
    bookingStatus.value = status;
    loadBookings();
  }

  Future<void> markHandled(SosAlertInfo a) async {
    if (await _run(_repo.markSosHandled(a.id), ok: 'Marked as handled')) await loadSos();
  }

  Future<bool> resolve(DisputeInfo d, {required bool refund, required String resolution}) async {
    final ok = await _run(_repo.resolveDispute(d.id, refund: refund, resolution: resolution),
        ok: refund ? 'Refunded and booking cancelled' : 'Dispute resolved');
    if (ok) await loadDisputes();
    return ok;
  }

  Future<bool> markPaid(PayoutRow p, {String? note}) async {
    final r = await _repo.markPayoutPaid(p.partnerId, note: note);
    return r.fold((f) {
      Snack.error(f.message);
      return false;
    }, (amount) {
      Snack.ok('Payout of Rs ${amount.round()} recorded for ${p.name}');
      payouts.removeWhere((x) => x.partnerId == p.partnerId);
      return true;
    });
  }
}
