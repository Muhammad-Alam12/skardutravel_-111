// Build-time switches that are not secrets.

/// Shows the "Demo accounts" helper on the login screens (tap to fill a demo login).
/// Turn this off for a production release.
const bool kShowDemoLogins = bool.fromEnvironment('SHOW_DEMO_LOGINS', defaultValue: true);

/// A login that exists on the demo server (`SEED_DEMO=true`).
class DemoAccount {
  final String label;
  final String login;
  final String password;
  const DemoAccount(this.label, this.login, this.password);
}

/// Demo logins offered in the traveler / partner app.
const kDemoAccounts = <DemoAccount>[
  DemoAccount('Traveler', 'traveler@demo.skardutravel.pk', 'demo1234'),
  DemoAccount('Host', 'host@demo.skardutravel.pk', 'demo1234'),
  DemoAccount('Driver', 'driver@demo.skardutravel.pk', 'demo1234'),
  DemoAccount('Guide', 'guide@demo.skardutravel.pk', 'demo1234'),
];

/// Demo logins offered in the admin app. The admin password is whatever the server's
/// ADMIN_PASSWORD is; `admin1234` matches the local demo setup in the README.
const kAdminDemoAccounts = <DemoAccount>[
  DemoAccount('Admin', 'admin@demo.skardutravel.pk', 'admin1234'),
  DemoAccount('Support', 'support@demo.skardutravel.pk', 'demo1234'),
];
