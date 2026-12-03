/// Matches the backend ProfileDTO from GET /users/get-profile.
class ProfileModel {
  ProfileModel({
    required this.name,
    required this.username,
    required this.email,
    this.phoneNo,
    this.profilePic,
  });

  final String name;
  final String username;
  final String email;
  final String? phoneNo;
  final String? profilePic;

  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    return ProfileModel(
      name: json['name'] as String? ?? '',
      username: json['username'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phoneNo: json['phoneNo'] as String?,
      profilePic: json['profilePic'] as String?,
    );
  }
}