import 'package:skardu_travel/core/constants/app_strings.dart';

/// Which app this build is: the traveler/partner app (`lib/main.dart`) or the staff
/// admin app (`lib/main_admin.dart`). Both share every feature; the flavor only changes
/// the entry screens, the theme colour and the title.
enum Flavor { user, admin }

class AppFlavor {
  AppFlavor._();

  static Flavor current = Flavor.user;

  static bool get isAdmin => current == Flavor.admin;

  static String get appName => isAdmin ? AppStrings.adminAppName : AppStrings.appName;

  /// Roles that may sign in to the admin app.
  static const adminRoles = {'admin', 'support'};
}
