import 'package:skardu_travel/core/utils/result.dart';

import '../entities/explore_entities.dart';

abstract class ExploreRepository {
  Future<Result<List<Destination>>> destinations({int? month});
  Future<Result<ItineraryPlan>> suggest(PlanRequest request);

  /// Saves the plan as a planner trip and returns the new trip id.
  Future<Result<int>> save(PlanRequest request, {String? title});
  Future<Result<FxRates>> rates(String base);
  Future<Result<FlightConditions>> flights();
  Future<Result<AssistantReply>> ask(String message);
}
