import 'package:skardu_travel/core/usecase/usecase.dart';
import 'package:skardu_travel/core/utils/result.dart';

import '../entities/explore_entities.dart';
import '../repositories/explore_repository.dart';

class GetDestinations extends UseCase<List<Destination>, int?> {
  const GetDestinations(this._repo);
  final ExploreRepository _repo;
  @override
  Future<Result<List<Destination>>> call(int? month) => _repo.destinations(month: month);
}

class SuggestItinerary extends UseCase<ItineraryPlan, PlanRequest> {
  const SuggestItinerary(this._repo);
  final ExploreRepository _repo;
  @override
  Future<Result<ItineraryPlan>> call(PlanRequest params) => _repo.suggest(params);
}

class SaveItinerary extends UseCase<int, PlanRequest> {
  const SaveItinerary(this._repo);
  final ExploreRepository _repo;
  @override
  Future<Result<int>> call(PlanRequest params) => _repo.save(params);
}

class GetFxRates extends UseCase<FxRates, String> {
  const GetFxRates(this._repo);
  final ExploreRepository _repo;
  @override
  Future<Result<FxRates>> call(String base) => _repo.rates(base);
}

class GetFlightConditions extends UseCase<FlightConditions, NoParams> {
  const GetFlightConditions(this._repo);
  final ExploreRepository _repo;
  @override
  Future<Result<FlightConditions>> call(NoParams params) => _repo.flights();
}

class AskAssistant extends UseCase<AssistantReply, String> {
  const AskAssistant(this._repo);
  final ExploreRepository _repo;
  @override
  Future<Result<AssistantReply>> call(String params) => _repo.ask(params);
}
