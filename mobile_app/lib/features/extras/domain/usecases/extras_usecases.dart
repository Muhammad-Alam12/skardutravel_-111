import 'package:skardu_travel/core/error/failures.dart';
import 'package:skardu_travel/core/usecase/usecase.dart';
import 'package:skardu_travel/core/utils/result.dart';

import '../entities/extras_entities.dart';
import '../repositories/extras_repository.dart';

class LatLngParams {
  final double lat;
  final double lng;
  const LatLngParams(this.lat, this.lng);
}

class GetWeather extends UseCase<Weather, LatLngParams> {
  const GetWeather(this._repo);
  final ExtrasRepository _repo;
  @override
  Future<Result<Weather>> call(LatLngParams p) => _repo.weather(p.lat, p.lng);
}

class GetEmergencyInfo extends UseCase<EmergencyInfo, LatLngParams?> {
  const GetEmergencyInfo(this._repo);
  final ExtrasRepository _repo;
  @override
  Future<Result<EmergencyInfo>> call(LatLngParams? p) => _repo.emergency(p?.lat, p?.lng);
}

class EstimateBudget extends UseCase<BudgetEstimate, BudgetInput> {
  const EstimateBudget(this._repo);
  final ExtrasRepository _repo;
  @override
  Future<Result<BudgetEstimate>> call(BudgetInput p) {
    if (p.days < 1 || p.people < 1) {
      return Future.value(const Err(ValidationFailure('Days and people must be at least 1')));
    }
    return _repo.budget(p);
  }
}

class PackingParams {
  final String season;
  final String activity;
  const PackingParams(this.season, this.activity);
  String get key => '${season}_$activity';
}

class GetPackingList extends UseCase<List<PackingItem>, PackingParams> {
  const GetPackingList(this._repo);
  final ExtrasRepository _repo;
  @override
  Future<Result<List<PackingItem>>> call(PackingParams p) => _repo.packing(p.season, p.activity);
}

class GetEvents extends UseCase<List<TravelEvent>, int?> {
  const GetEvents(this._repo);
  final ExtrasRepository _repo;
  @override
  Future<Result<List<TravelEvent>>> call(int? month) => _repo.events(month: month);
}

class GetGuides extends UseCase<List<InfoGuide>, NoParams> {
  const GetGuides(this._repo);
  final ExtrasRepository _repo;
  @override
  Future<Result<List<InfoGuide>>> call(NoParams p) => _repo.guides();
}

class GetPhrasebook extends UseCase<List<Phrase>, NoParams> {
  const GetPhrasebook(this._repo);
  final ExtrasRepository _repo;
  @override
  Future<Result<List<Phrase>>> call(NoParams p) => _repo.phrasebook();
}

class CreateTripShare extends UseCase<ShareLink, (int?, int)> {
  const CreateTripShare(this._repo);
  final ExtrasRepository _repo;
  @override
  Future<Result<ShareLink>> call((int?, int) p) => _repo.createShare(bookingId: p.$1, hours: p.$2);
}

class GetReferral extends UseCase<Referral, NoParams> {
  const GetReferral(this._repo);
  final ExtrasRepository _repo;
  @override
  Future<Result<Referral>> call(NoParams p) => _repo.referral();
}

class SosParams {
  final double lat;
  final double lng;
  final String? message;
  const SosParams(this.lat, this.lng, {this.message});
}

class SendSos extends UseCase<void, SosParams> {
  const SendSos(this._repo);
  final ExtrasRepository _repo;
  @override
  Future<Result<void>> call(SosParams p) => _repo.sos(p.lat, p.lng, message: p.message);
}

class GetGuide extends UseCase<InfoGuide, String> {
  const GetGuide(this._repo);
  final ExtrasRepository _repo;
  @override
  Future<Result<InfoGuide>> call(String slug) => _repo.guide(slug);
}

class FuelParams {
  final double fromLat, fromLng, toLat, toLng;
  const FuelParams(this.fromLat, this.fromLng, this.toLat, this.toLng);
}

class GetFuelStops extends UseCase<FuelInfo, FuelParams> {
  const GetFuelStops(this._repo);
  final ExtrasRepository _repo;
  @override
  Future<Result<FuelInfo>> call(FuelParams p) => _repo.fuelAlongRoute(p.fromLat, p.fromLng, p.toLat, p.toLng);
}

class GetPlacePosts extends UseCase<List<TravelerPost>, int> {
  const GetPlacePosts(this._repo);
  final ExtrasRepository _repo;
  @override
  Future<Result<List<TravelerPost>>> call(int placeId) => _repo.posts(placeId);
}

class GetLostFound extends UseCase<List<LostFoundItem>, NoParams> {
  const GetLostFound(this._repo);
  final ExtrasRepository _repo;
  @override
  Future<Result<List<LostFoundItem>>> call(NoParams p) => _repo.lostFound();
}
