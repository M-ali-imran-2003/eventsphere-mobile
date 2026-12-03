/// Matches the backend Organization entity from GET /organization/my-org.
class OrganizationModel {
  OrganizationModel({
    required this.id,
    required this.name,
    required this.email,
    required this.isActive,
    this.imageUrl,
    this.pendingBalance = 0,
  });

  final String id;
  final String name;
  final String email;
  final String? imageUrl;
  final bool isActive; // backend status == ACTIVE
  final double pendingBalance;

  factory OrganizationModel.fromJson(Map<String, dynamic> json) {
    return OrganizationModel(
      id: json['id']?.toString() ?? '',
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      imageUrl: json['imageUrl'] as String?,
      isActive: json['status'] == 'ACTIVE',
      pendingBalance: (json['pendingBalance'] as num?)?.toDouble() ?? 0,
    );
  }
}