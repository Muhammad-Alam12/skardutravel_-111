import 'package:skardu_travel/core/error/failures.dart';
import 'package:skardu_travel/core/usecase/usecase.dart';
import 'package:skardu_travel/core/utils/result.dart';

import '../entities/admin_entities.dart';
import '../repositories/admin_repository.dart';

class GetAdminDashboard extends UseCase<AdminDashboard, NoParams> {
  const GetAdminDashboard(this._repo);
  final AdminRepository _repo;
  @override
  Future<Result<AdminDashboard>> call(NoParams params) => _repo.dashboard();
}

class DecisionParams {
  final String kind;
  final int id;
  final bool approve;
  const DecisionParams(this.kind, this.id, {required this.approve});
}

/// Approve or reject a pending hotel / vehicle / tour / place / road report / post.
class DecidePending extends UseCase<void, DecisionParams> {
  const DecidePending(this._repo);
  final AdminRepository _repo;
  @override
  Future<Result<void>> call(DecisionParams params) async {
    if (!AdminKinds.approvals.contains(params.kind)) return Err(ValidationFailure('Unknown kind ${params.kind}'));
    return _repo.decide(params.kind, params.id, params.approve ? 'approved' : 'rejected');
  }
}

class BroadcastParams {
  final String title;
  final String body;
  final String? role;
  const BroadcastParams(this.title, this.body, {this.role});
}

/// Sends a notification to everyone (or every user with [BroadcastParams.role]).
class SendBroadcast extends UseCase<int, BroadcastParams> {
  const SendBroadcast(this._repo);
  final AdminRepository _repo;
  @override
  Future<Result<int>> call(BroadcastParams params) async {
    if (params.title.trim().isEmpty || params.body.trim().isEmpty) {
      return const Err(ValidationFailure('Title and message are required'));
    }
    return _repo.broadcast(title: params.title.trim(), body: params.body.trim(), role: params.role);
  }
}
