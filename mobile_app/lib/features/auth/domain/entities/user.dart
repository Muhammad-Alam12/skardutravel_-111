/// App user. `role` decides which tools are shown: user | host | driver | guide | admin | support.
class User {
  final int id;
  final String? email;
  final String? phone;
  final String fullName;
  final String role;
  final String verification;
  final bool isActive;
  final String? nationality;
  final String? avatarUrl;
  final int loyaltyPoints;
  final DateTime? createdAt;
  final String? cnicOrPassport;
  final String? emergencyContact;
  final String? payoutAccount;
  final List<String> badges;

  const User({
    required this.id,
    required this.fullName,
    required this.role,
    this.email,
    this.phone,
    this.verification = 'pending',
    this.isActive = true,
    this.nationality,
    this.avatarUrl,
    this.loyaltyPoints = 0,
    this.createdAt,
    this.cnicOrPassport,
    this.emergencyContact,
    this.payoutAccount,
    this.badges = const [],
  });

  bool get isHost => role == 'host';
  bool get isDriver => role == 'driver';
  bool get isGuide => role == 'guide';
  bool get isPartner => isHost || isDriver || isGuide;
  bool get isVerified => verification == 'approved';
  bool get isAdmin => role == 'admin';
  /// Admin or support: may open the admin panel.
  bool get isStaff => role == 'admin' || role == 'support';

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }
}
