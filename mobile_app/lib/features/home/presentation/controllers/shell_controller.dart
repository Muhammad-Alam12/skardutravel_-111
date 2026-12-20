import 'package:get/get.dart';

/// Bottom navigation state. Tabs: 0 Home, 1 Map, 2 Trips, 3 Profile.
class ShellController extends GetxController {
  final index = 0.obs;
  final visited = <int>{0}.obs;

  @override
  void onInit() {
    super.onInit();
    final a = Get.arguments;
    if (a is int && a >= 0 && a < 4) go(a);
  }

  void go(int i) {
    index.value = i;
    visited.add(i);
  }
}
