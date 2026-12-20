import 'package:skardu_travel/core/usecase/usecase.dart';
import 'package:skardu_travel/core/utils/result.dart';

import '../entities/earnings.dart';
import '../repositories/partner_repository.dart';

class GetEarnings extends UseCase<Earnings, NoParams> {
  const GetEarnings(this._repo);
  final PartnerRepository _repo;
  @override
  Future<Result<Earnings>> call(NoParams p) => _repo.earnings();
}
