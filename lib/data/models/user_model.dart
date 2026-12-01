class AppUser {
  final int id;
  final String email;
  final String firstName;
  final String lastName;
  final String? fullName;
  final String? phone;
  final String role;
  final bool isSuperuser;

  const AppUser({
    required this.id,
    required this.email,
    required this.firstName,
    required this.lastName,
    this.fullName,
    this.phone,
    required this.role,
    this.isSuperuser = false,
  });

  bool get isAdmin => role.toUpperCase() == 'ADMIN' || isSuperuser;
  bool get isManager => role.toUpperCase() == 'MANAGER';
  bool get isExecutive => role.toUpperCase() == 'EXECUTIVE';

  String get displayName {
    if (fullName != null && fullName!.trim().isNotEmpty) return fullName!.trim();
    final combined = '$firstName $lastName'.trim();
    return combined.isNotEmpty ? combined : email;
  }

  String get initial {
    final source = firstName.isNotEmpty ? firstName : email;
    return source.isNotEmpty ? source[0].toUpperCase() : 'U';
  }

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: (json['id'] as num?)?.toInt() ?? 0,
      email: (json['email'] ?? '').toString(),
      firstName: (json['first_name'] ?? '').toString(),
      lastName: (json['last_name'] ?? '').toString(),
      fullName: json['full_name']?.toString(),
      phone: json['phone']?.toString(),
      role: (json['role'] ?? 'EXECUTIVE').toString().toUpperCase(),
      isSuperuser: json['is_superuser'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'first_name': firstName,
        'last_name': lastName,
        'full_name': fullName,
        'phone': phone,
        'role': role,
        'is_superuser': isSuperuser,
      };
}

class LoginResponse {
  final String access;
  final String refresh;
  final AppUser user;

  const LoginResponse({
    required this.access,
    required this.refresh,
    required this.user,
  });

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    return LoginResponse(
      access: (json['access'] ?? '').toString(),
      refresh: (json['refresh'] ?? '').toString(),
      user: AppUser.fromJson(
        (json['user'] as Map<String, dynamic>?) ?? const {},
      ),
    );
  }
}
