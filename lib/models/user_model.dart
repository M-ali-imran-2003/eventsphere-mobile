/// NOTE: field names are a best guess based on the JWT auth flow in
/// AuthController/AuthService (returns something like
/// { token, userId, name, email, role }) — confirm the exact JSON
/// keys against the real response before wiring the login screen.
class UserModel {
  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.token,
  });

  final String id;
  final String name;
  final String email;
  final String role; // "USER" or "ORGANIZER" — mirrors backend UserRole
  final String token;

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['userId']?.toString() ?? json['id']?.toString() ?? '',
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      role: json['role'] as String? ?? 'USER',
      token: json['token'] as String? ?? '',
    );
  }
}
