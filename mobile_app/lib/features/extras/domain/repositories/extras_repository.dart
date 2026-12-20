import 'dart:io';

import 'package:skardu_travel/core/utils/result.dart';

import '../entities/extras_entities.dart';

abstract class ExtrasRepository {
  Future<Result<Weather>> weather(double lat, double lng);
  /// Online result is cached; offline returns the cache or national numbers.
  Future<Result<EmergencyInfo>> emergency(double? lat, double? lng);
  Future<Result<ShareLink>> createShare({int? bookingId, int hours = 6});
  Future<Result<void>> pushShareLocation(String token, double lat, double lng);
  Future<Result<List<InfoGuide>>> guides();
  Future<Result<InfoGuide>> guide(String slug);
  Future<Result<BudgetEstimate>> budget(BudgetInput input);
  Future<Result<List<PackingItem>>> packing(String season, String activity);
  Map<String, bool> packingChecks(String listKey);
  Future<void> savePackingChecks(String listKey, Map<String, bool> checks);
  Future<Result<FuelInfo>> fuelAlongRoute(double fromLat, double fromLng, double toLat, double toLng);
  Future<Result<List<TravelerPost>>> posts(int placeId);
  Future<Result<void>> addPost(int placeId, {required String body, required String kind, File? photo});
  Future<Result<List<TravelEvent>>> events({int? month});
  Future<Result<List<Phrase>>> phrasebook();
  Future<Result<Referral>> referral();
  Future<Result<List<LostFoundItem>>> lostFound();
  Future<Result<void>> addLostFound(Map<String, dynamic> body, {File? photo});
  Future<Result<void>> resolveLostFound(int id);
  /// POST /sos with the user's location.
  Future<Result<void>> sos(double lat, double lng, {String? message});
}
