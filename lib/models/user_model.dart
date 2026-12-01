/// Matches the backend LoginResponse: { accessToken, refreshToken, role }.
class UserModel {
  UserModel({
    required this.role,
    required this.accessToken,
    required this.refreshToken,
  });

  final String role; // ADMIN | ORGANIZER | ATTENDEE
  final String accessToken;
  final String refreshToken;

  bool get isOrganizer => role == 'ORGANIZER';

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      role: json['role'] as String? ?? '',
      accessToken: json['accessToken'] as String? ?? '',
      refreshToken: json['refreshToken'] as String? ?? '',
    );
  }
}