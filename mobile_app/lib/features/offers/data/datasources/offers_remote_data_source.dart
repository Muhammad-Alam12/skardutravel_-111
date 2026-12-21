import 'package:skardu_travel/core/network/api_client.dart';
import 'package:skardu_travel/core/utils/json.dart';

import '../models/offer_model.dart';

class OffersRemoteDataSource {
  OffersRemoteDataSource(this._api);
  final ApiClient _api;

  Future<List<OfferModel>> live({String? targetType, int? targetId}) async =>
      asMapList(await _api.get('/offers', query: {'target_type': targetType, 'target_id': targetId}))
          .map(OfferModel.fromJson)
          .toList();

  Future<List<OfferModel>> mine() async => asMapList(await _api.get('/offers/mine')).map(OfferModel.fromJson).toList();

  Future<OfferModel> create(Map<String, dynamic> body) async =>
      OfferModel.fromJson(asMap(await _api.post('/offers', body: body)));

  Future<OfferModel> update(int id, Map<String, dynamic> body) async =>
      OfferModel.fromJson(asMap(await _api.patch('/offers/$id', body: body)));

  Future<void> delete(int id) async => _api.delete('/offers/$id');
}
