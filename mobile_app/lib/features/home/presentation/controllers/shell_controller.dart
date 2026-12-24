import 'package:get/get.dart';

/// Bottom navigation state. Tabs: 0 Home, 1 Trips, 2 Explore, 3 Map, 4 Profile.
class ShellController extends GetxController {
  static const homeTab = 0;
  static const tripsTab = 1;
  static const exploreTab = 2;
  static const mapTab = 3;
  static const profileTab = 4;
  static const tabCount = 5;

  final index = 0.obs;
  final visited = <int>{0}.obs;

  @override
  void onInit() {
    super.onInit();
    final a = Get.arguments;
    if (a is int && a >= 0 && a < tabCount) go(a);
  }

  void go(int i) {
    index.value = i;
    visited.add(i);
  }
}
