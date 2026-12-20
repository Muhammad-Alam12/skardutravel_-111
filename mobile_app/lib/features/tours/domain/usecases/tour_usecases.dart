import 'package:skardu_travel/core/usecase/usecase.dart';
import 'package:skardu_travel/core/utils/result.dart';

import '../entities/tour.dart';
import '../repositories/tours_repository.dart';

class TourQuery {
  final String? q;
  final String? kind;
  final int? trekId;
  const TourQuery({this.q, this.kind, this.trekId});
}

class GetTours extends UseCase<List<Tour>, TourQuery> {
  const GetTours(this._repo);
  final ToursRepository _repo;
  @override
  Future<Result<List<Tour>>> call(TourQuery params) => _repo.tours(q: params.q, kind: params.kind, trekId: params.trekId);
}

class GetTour extends UseCase<Tour, int> {
  const GetTour(this._repo);
  final ToursRepository _repo;
  @override
  Future<Result<Tour>> call(int params) => _repo.tour(params);
}

class GetTreks extends UseCase<List<Trek>, String?> {
  const GetTreks(this._repo);
  final ToursRepository _repo;
  @override
  Future<Result<List<Trek>>> call(String? params) => _repo.treks(q: params);
}

class GetTrek extends UseCase<Trek, int> {
  const GetTrek(this._repo);
  final ToursRepository _repo;
  @override
  Future<Result<Trek>> call(int params) => _repo.trek(params);
}

class GetMyTours extends UseCase<List<Tour>, NoParams> {
  const GetMyTours(this._repo);
  final ToursRepository _repo;
  @override
  Future<Result<List<Tour>>> call(NoParams params) => _repo.myTours();
}
