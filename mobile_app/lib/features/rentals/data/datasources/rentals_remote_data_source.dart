import 'package:skardu_travel/core/network/api_client.dart';
import 'package:skardu_travel/core/utils/formatters.dart';
import 'package:skardu_travel/core/utils/json.dart';

import '../models/rental_model.dart';

class RentalsRemoteDataSource {
  RentalsRemoteDataSource(this._api);
  final ApiClient _api;

  Future<List<RentalCarModel>> list(Map<String, dynamic> query) async =>
      asMapList(await _api.get('/rentals', query: query)).map(RentalCarModel.fromJson).toList();

  Future<RentalCarModel> detail(int id, {DateTime? start, DateTime? end}) async => RentalCarModel.fromJson(asMap(await _api.get(
        '/rentals/$id',
        query: {
          'start_date': start == null ? null : Fmt.apiDate(start),
          'end_date': end == null ? null : Fmt.apiDate(end),
        },
      )));
}
