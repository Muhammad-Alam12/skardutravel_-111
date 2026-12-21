// Admin flavor: staff-only login, demo-account helper, and session rules.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/app/flavor.dart';
import 'package:skardu_travel/app/routes/app_routes.dart';
import 'package:skardu_travel/app/theme/app_theme.dart';
import 'package:skardu_travel/app/translations/app_translations.dart';
import 'package:skardu_travel/core/constants/app_config.dart';
import 'package:skardu_travel/core/error/failures.dart';
import 'package:skardu_travel/core/utils/result.dart';
import 'package:skardu_travel/core/widgets/admin_badge.dart';
import 'package:skardu_travel/features/auth/domain/entities/user.dart';
import 'package:skardu_travel/features/auth/domain/repositories/auth_repository.dart';
import 'package:skardu_travel/features/auth/domain/usecases/auth_usecases.dart';
import 'package:skardu_travel/features/auth/presentation/controllers/auth_controller.dart';
import 'package:skardu_travel/features/auth/presentation/controllers/session_controller.dart';
import 'package:skardu_travel/features/auth/presentation/pages/login_page.dart';

/// Signs in any demo login with its role; counts logouts.
class FakeAuthRepository implements AuthRepository {
  int logouts = 0;
  String? token;

  static const roles = {
    'traveler@demo.skardutravel.pk': 'user',
    'host@demo.skardutravel.pk': 'host',
    'admin@demo.skardutravel.pk': 'admin',
    'support@demo.skardutravel.pk': 'support',
  };

  @override
  Future<Result<User>> login(String login, String password) async {
    final role = roles[login];
    if (role == null) return const Err(ServerFailure('Wrong login or password', statusCode: 401));
    token = 't';
    return Ok(User(id: 1, fullName: 'Demo $role', role: role, email: login));
  }

  @override
  Future<void> logout() async {
    logouts++;
    token = null;
  }

  @override
  bool get hasToken => token != null;

  @override
  User? cachedUser() => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => Future.value(const Err<Never>(UnknownFailure('unused')));
}

Widget _app() => GetMaterialApp(
      theme: AppTheme.light(seedColor: AppFlavor.isAdmin ? AppTheme.adminSeed : AppTheme.seed),
      translations: AppTranslations(),
      locale: AppTranslations.english,
      initialRoute: Routes.login,
      getPages: [
        GetPage(name: Routes.login, page: () => const LoginPage()),
        GetPage(name: Routes.admin, page: () => const Scaffold(body: Text('ADMIN HOME'))),
        GetPage(name: Routes.shell, page: () => const Scaffold(body: Text('USER HOME'))),
        GetPage(name: Routes.register, page: () => const Scaffold(body: Text('REGISTER'))),
      ],
    );

void main() {
  late FakeAuthRepository repo;
  late SessionController session;

  void setUpFlavor(Flavor f) {
    AppFlavor.current = f;
    repo = FakeAuthRepository();
    session = Get.put(SessionController(repo));
    if (f == Flavor.admin) {
      session
        ..homeRoute = Routes.admin
        ..canUse = ((u) => AppFlavor.adminRoles.contains(u.role))
        ..deniedMessage = 'This account is not an admin';
    }
    Get.put(AuthController(Login(repo), Register(repo), session));
  }

  tearDown(() {
    Get.reset();
    AppFlavor.current = Flavor.user;
  });

  test('demo logins are configured', () {
    expect(kShowDemoLogins, isTrue);
    expect(kDemoAccounts.map((a) => a.login),
        containsAll(['traveler@demo.skardutravel.pk', 'host@demo.skardutravel.pk', 'driver@demo.skardutravel.pk', 'guide@demo.skardutravel.pk']));
    expect(kDemoAccounts.every((a) => a.password == 'demo1234'), isTrue);
    expect(AppFlavor.adminRoles, {'admin', 'support'});
  });

  testWidgets('user app login shows demo accounts and fills the form', (tester) async {
    setUpFlavor(Flavor.user);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    expect(find.text('Skardu Travel'), findsOneWidget);
    expect(find.text('Demo accounts'), findsOneWidget);
    expect(find.byType(AdminBadge), findsNothing);
    expect(find.text('New here? Create an account'), findsOneWidget);
    for (final label in ['Traveler', 'Host', 'Driver', 'Guide']) {
      expect(find.widgetWithText(ActionChip, label), findsOneWidget);
    }
    await tester.tap(find.widgetWithText(ActionChip, 'Host'));
    await tester.pump();
    expect(find.text('host@demo.skardutravel.pk'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
    await tester.pumpAndSettle();
    expect(find.text('USER HOME'), findsOneWidget);
    expect(session.user.value?.role, 'host');
  });

  testWidgets('admin app: staff sign-in turns away non-admin accounts', (tester) async {
    setUpFlavor(Flavor.admin);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    expect(find.text('Skardu Travel Admin'), findsOneWidget);
    expect(find.byType(AdminBadge), findsOneWidget);
    expect(find.text('New here? Create an account'), findsNothing);
    expect(find.widgetWithText(ActionChip, 'Admin'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, 'Traveler'), findsNothing);

    await tester.enterText(find.byKey(const ValueKey('login_field')), 'traveler@demo.skardutravel.pk');
    await tester.enterText(find.byKey(const ValueKey('password_field')), 'demo1234');
    await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
    await tester.pumpAndSettle();
    expect(find.text('This account is not an admin'), findsOneWidget);
    expect(session.user.value, isNull);
    expect(repo.logouts, 1, reason: 'the token of the refused account is dropped');
    expect(repo.hasToken, isFalse);

    await tester.tap(find.widgetWithText(ActionChip, 'Support'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
    await tester.pumpAndSettle();
    expect(find.text('ADMIN HOME'), findsOneWidget);
    expect(session.user.value?.role, 'support');
  });

  testWidgets('expired session logs out once and returns to login', (tester) async {
    setUpFlavor(Flavor.admin);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    session.start(const User(id: 1, fullName: 'Admin', role: 'admin'));
    Get.offAllNamed(Routes.admin);
    await tester.pumpAndSettle();
    session.onUnauthorized();
    session.onUnauthorized(); // a burst of 401s must not log out twice
    await tester.pumpAndSettle();
    expect(repo.logouts, 1);
    expect(session.user.value, isNull);
    expect(find.text('Skardu Travel Admin'), findsOneWidget);
    expect(find.text('Your session has expired. Please log in again.'), findsOneWidget);
    // let the snackbar finish before the tree is torn down
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });
}
