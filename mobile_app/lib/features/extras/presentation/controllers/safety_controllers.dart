import 'dart:async';

import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import 'package:skardu_travel/core/network/api_client.dart';
import 'package:skardu_travel/core/utils/location.dart';
import 'package:skardu_travel/core/widgets/snack.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain/entities/extras_entities.dart';
import '../../domain/repositories/extras_repository.dart';
import '../../domain/usecases/extras_usecases.dart';

/// Weather at the user's location (or Skardu), with snow alerts.
class WeatherController extends GetxController {
  WeatherController(this._weather);
  final GetWeather _weather;

  final weather = Rxn<Weather>();
  final loading = false.obs;
  final error = RxnString();
  final placeLabel = 'Skardu'.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    loading.value = true;
    error.value = null;
    final p = await LocationHelper.current();
    placeLabel.value = p == null ? 'Skardu' : 'Your location';
    final r = await _weather(LatLngParams(p?.latitude ?? LocationHelper.skarduLat, p?.longitude ?? LocationHelper.skarduLng));
    loading.value = false;
    r.fold((f) => error.value = f.message, (w) => weather.value = w);
  }
}

/// Emergency numbers + nearest hospitals/police (cached for offline) and the SOS button.
class EmergencyController extends GetxController {
  EmergencyController(this._info, this._sos);
  final GetEmergencyInfo _info;
  final SendSos _sos;

  /// Tag of the trip-share controller behind the SOS page's "Share live trip" switch.
  static const shareTag = 'sos';

  final info = Rxn<EmergencyInfo>();
  final loading = false.obs;
  final sending = false.obs;

  /// The closest hospital in [info], if the server sent one.
  EmergencyPlace? get nearestHospital =>
      info.value?.nearest.firstWhereOrNull((p) => p.category == 'hospital') ?? info.value?.nearest.firstOrNull;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    loading.value = true;
    final p = await LocationHelper.current();
    final r = await _info(p == null ? null : LatLngParams(p.latitude, p.longitude));
    loading.value = false;
    info.value = r.fold((_) => EmergencyInfo.fallback, (v) => v);
  }

  Future<void> directions(EmergencyPlace p) async {
    final ok = await launchUrl(Uri.parse('https://www.google.com/maps/dir/?api=1&destination=${p.lat},${p.lng}'),
        mode: LaunchMode.externalApplication);
    if (!ok) Snack.error('Cannot open maps');
  }

  Future<void> call(String phone) async {
    if (!await launchUrl(Uri(scheme: 'tel', path: phone))) Snack.error('Cannot open the dialer');
  }

  /// Sends the SOS. If there is no internet, opens an SMS to Rescue 1122 with the coordinates instead.
  Future<void> sendSos({String? message}) async {
    sending.value = true;
    final p = await LocationHelper.current();
    final lat = p?.latitude ?? LocationHelper.skarduLat;
    final lng = p?.longitude ?? LocationHelper.skarduLng;
    final r = await _sos(SosParams(lat, lng, message: message));
    sending.value = false;
    await r.fold((f) async {
      Snack.error('SOS not delivered (${f.message}). Opening SMS instead.');
      final body = 'SOS from Skardu Travel user. Location: https://maps.google.com/?q=$lat,$lng ${message ?? ''}';
      await launchUrl(Uri(scheme: 'sms', path: '1122', queryParameters: {'body': body}));
    }, (_) async {
      Snack.ok('SOS sent. Our team has your location. Call 1122 if you are in danger.');
    });
  }
}

/// Live trip sharing: creates a link and keeps pushing the location while active.
class TripShareController extends GetxController {
  TripShareController(this._create, this._repo);
  final CreateTripShare _create;
  final ExtrasRepository _repo;

  int? bookingId;
  final link = Rxn<ShareLink>();
  final hours = 6.obs;
  final sharing = false.obs;
  final busy = false.obs;
  final lastPush = Rxn<DateTime>();
  StreamSubscription<dynamic>? _pos;

  String get url => link.value == null ? '' : ApiConfig.resolveUrl(link.value!.url);

  @override
  void onInit() {
    super.onInit();
    final a = Get.arguments;
    bookingId = a is int ? a : null;
  }

  Future<void> start() async {
    busy.value = true;
    final r = await _create((bookingId, hours.value));
    busy.value = false;
    await r.fold((f) async => Snack.error(f.message), (l) async {
      link.value = l;
      sharing.value = true;
      final p = await LocationHelper.current();
      if (p != null) await _push(p.latitude, p.longitude);
      _pos?.cancel();
      _pos = LocationHelper.stream(distanceFilter: 100).listen((p) => _push(p.latitude, p.longitude), onError: (Object _) {});
      await share();
    });
  }

  Future<void> _push(double lat, double lng) async {
    final l = link.value;
    if (l == null) return;
    final r = await _repo.pushShareLocation(l.token, lat, lng);
    if (r.isOk) lastPush.value = DateTime.now();
  }

  Future<void> share() async {
    if (url.isEmpty) return;
    await SharePlus.instance.share(ShareParams(
      text: 'Follow my trip live on Skardu Travel (link valid ${hours.value} h): $url',
      subject: 'My live trip',
    ));
  }

  void stop() {
    _pos?.cancel();
    _pos = null;
    sharing.value = false;
  }

  @override
  void onClose() {
    stop();
    super.onClose();
  }
}
