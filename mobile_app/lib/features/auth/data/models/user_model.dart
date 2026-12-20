import 'package:skardu_travel/core/utils/json.dart';

import '../../domain/entities/user.dart';

class UserModel extends User {
  const UserModel({
    required super.id,
    required super.fullName,
    required super.role,
    super.email,
    super.phone,
    super.verification,
    super.isActive,
    super.nationality,
    super.avatarUrl,
    super.loyaltyPoints,
    super.createdAt,
    super.cnicOrPassport,
    super.emergencyContact,
    super.payoutAccount,
    super.badges,
  });

  factory UserModel.fromJson(Map<String, dynamic> j) => UserModel(
        id: asInt(j['id']),
        email: asStringOrNull(j['email']),
        phone: asStringOrNull(j['phone']),
        fullName: asString(j['full_name']),
        role: asString(j['role'], 'user'),
        verification: asString(j['verification'], 'pending'),
        isActive: asBool(j['is_active'], true),
        nationality: asStringOrNull(j['nationality']),
        avatarUrl: asStringOrNull(j['avatar_url']),
        loyaltyPoints: asInt(j['loyalty_points']),
        createdAt: asDateTime(j['created_at']),
        cnicOrPassport: asStringOrNull(j['cnic_or_passport']),
        emergencyContact: asStringOrNull(j['emergency_contact']),
        payoutAccount: asStringOrNull(j['payout_account']),
        badges: asStringList(j['badges']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'phone': phone,
        'full_name': fullName,
        'role': role,
        'verification': verification,
        'is_active': isActive,
        'nationality': nationality,
        'avatar_url': avatarUrl,
        'loyalty_points': loyaltyPoints,
        'created_at': createdAt?.toIso8601String(),
        'cnic_or_passport': cnicOrPassport,
        'emergency_contact': emergencyContact,
        'payout_account': payoutAccount,
        'badges': badges,
      };
}
