import 'package:skardu_travel/core/network/api_client.dart';
import 'package:skardu_travel/core/utils/json.dart';

import '../../domain/entities/earnings.dart';

class PartnerRemoteDataSource {
  PartnerRemoteDataSource(this._api);
  final ApiClient _api;

  static Earnings earningsFromJson(Map<String, dynamic> j) => Earnings(
        totalBookings: asInt(j['total_bookings']),
        gross: asDouble(j['gross']),
        commission: asDouble(j['commission']),
        net: asDouble(j['net']),
        byMonth: asMapList(j['by_month']).map((m) => MonthlyEarning(asString(m['month']), asDouble(m['net']))).toList(),
      );

  Future<Earnings> earnings() async => earningsFromJson(asMap(await _api.get('/partner/earnings')));
}
