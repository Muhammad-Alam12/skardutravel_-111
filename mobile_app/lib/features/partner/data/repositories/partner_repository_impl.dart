import 'package:skardu_travel/core/storage/local_storage.dart';
import 'package:skardu_travel/core/utils/json.dart';
import 'package:skardu_travel/core/utils/result.dart';

import '../../domain/entities/earnings.dart';
import '../../domain/repositories/partner_repository.dart';
import '../datasources/partner_remote_data_source.dart';

class PartnerRepositoryImpl implements PartnerRepository {
  PartnerRepositoryImpl(this._remote, this._storage);
  final PartnerRemoteDataSource _remote;
  final LocalStorage _storage;

  static const _kPending = 'pending_checkins';

  @override
  Future<Result<Earnings>> earnings() => guard(_remote.earnings);

  @override
  List<String> pendingCheckIns() => asStringList(_storage.read(_kPending));

  @override
  Future<void> addPendingCheckIn(String code) async {
    final list = pendingCheckIns();
    if (!list.contains(code)) list.add(code);
    await _storage.write(_kPending, list);
  }

  @override
  Future<void> removePendingCheckIn(String code) async {
    final list = pendingCheckIns()..remove(code);
    await _storage.write(_kPending, list);
  }
}
