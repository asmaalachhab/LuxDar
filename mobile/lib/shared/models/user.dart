class AppUser {
  AppUser({
    required this.id,
    required this.email,
    this.phone,
    required this.role,
    this.firstName,
    this.lastName,
    this.avatarUrl,
    this.language = 'fr',
    this.emailVerified = false,
    this.phoneVerified = false,
    this.kycVerified = false,
  });

  final String id;
  final String email;
  final String? phone;
  final String role; // client | agent | owner | admin
  final String? firstName;
  final String? lastName;
  final String? avatarUrl;
  final String language;
  final bool emailVerified;
  final bool phoneVerified;
  final bool kycVerified;

  String get displayName => [firstName, lastName].whereType<String>().join(' ').trim().isEmpty
      ? email
      : '${firstName ?? ''} ${lastName ?? ''}'.trim();

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: j['id'] as String,
        email: j['email'] as String,
        phone: j['phone'] as String?,
        role: (j['role'] as String?) ?? 'client',
        firstName: j['firstName'] as String?,
        lastName: j['lastName'] as String?,
        avatarUrl: j['avatarUrl'] as String?,
        language: (j['language'] as String?) ?? 'fr',
        emailVerified: j['emailVerified'] == true,
        phoneVerified: j['phoneVerified'] == true,
        kycVerified: j['kycVerified'] == true,
      );
}
