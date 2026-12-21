import 'app/flavor.dart';
import 'main.dart';

/// "Skardu Travel Admin": the staff app for admin and support accounts.
///
/// Same code base as the traveler app, but it opens on the admin login, then the admin dashboard
/// (approvals, manage listings, users, promo codes, broadcast, analytics, events & guides) with a drawer.
/// Build: flutter build apk --release --flavor admin -t lib/main_admin.dart
Future<void> main() => bootstrap(Flavor.admin);
