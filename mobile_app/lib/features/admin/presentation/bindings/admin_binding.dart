import 'package:get/get.dart';
import 'package:skardu_travel/core/network/api_client.dart';
import 'package:skardu_travel/features/partner/presentation/controllers/editors.dart';
import 'package:skardu_travel/features/tours/domain/repositories/tours_repository.dart';

import '../../domain/repositories/admin_repository.dart';
import '../../domain/usecases/admin_usecases.dart';
import '../controllers/admin_controllers.dart';

/// Every admin page shares these controllers (fenix: re-created when a page needs them again).
/// Also registers the admin [HotelEditor] / [TourEditor] used by the shared partner forms.
class AdminBinding extends Bindings {
  @override
  void dependencies() {
    final repo = Get.find<AdminRepository>();
    Get.lazyPut(() => AdminDashboardController(GetAdminDashboard(repo), repo), fenix: true);
    Get.lazyPut(() => AdminApprovalsController(repo, DecidePending(repo)), fenix: true);
    Get.lazyPut(() => AdminManageController(repo), fenix: true);
    Get.lazyPut(() => AdminUsersController(repo), fenix: true);
    Get.lazyPut(() => AdminToolsController(repo, SendBroadcast(repo)), fenix: true);
    Get.lazyPut(() => AdminOpsController(repo), fenix: true);
    Get.lazyPut<HotelEditor>(() => AdminHotelEditor(repo, Get.find<ApiClient>()), tag: adminEditorTag, fenix: true);
    Get.lazyPut<TourEditor>(() => AdminTourEditor(repo, Get.find<ToursRepository>()), tag: adminEditorTag, fenix: true);
  }
}
