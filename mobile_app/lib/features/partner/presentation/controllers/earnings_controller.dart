import 'package:get/get.dart';
import 'package:skardu_travel/core/usecase/usecase.dart';

import '../../domain/entities/earnings.dart';
import '../../domain/usecases/partner_usecases.dart';

class EarningsController extends GetxController {
  EarningsController(this._get);
  final GetEarnings _get;

  final earnings = Rxn<Earnings>();
  final loading = false.obs;
  final error = RxnString();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    loading.value = true;
    error.value = null;
    final r = await _get(const NoParams());
    loading.value = false;
    r.fold((f) => error.value = f.message, (e) => earnings.value = e);
  }
}
