enum UserRole { caller, host }

UserRole roleFromString(String value) {
  return value == 'host' ? UserRole.host : UserRole.caller;
}

String roleToString(UserRole role) => role == UserRole.host ? 'host' : 'caller';

class AppUser {
  const AppUser({
    required this.uid,
    required this.email,
    required this.name,
    required this.role,
    required this.walletBalance,
    required this.createdAt,
  });

  final String uid;
  final String email;
  final String name;
  final UserRole role;
  final double walletBalance;
  final DateTime createdAt;

  factory AppUser.fromMap(Map<String, dynamic> data) {
    return AppUser(
      uid: (data['id'] as String?) ?? '',
      email: (data['email'] as String?) ?? '',
      name: (data['name'] as String?) ?? '',
      role: roleFromString((data['role'] as String?) ?? 'caller'),
      walletBalance: (data['wallet_balance'] as num?)?.toDouble() ?? 0,
      createdAt: DateTime.tryParse((data['created_at'] as String?) ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'name': name,
      'role': roleToString(role),
      'wallet_balance': walletBalance,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
