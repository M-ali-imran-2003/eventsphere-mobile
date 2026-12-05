/// Matches the backend ScanTicketResponse.
class ScanResultModel {
  ScanResultModel({
    required this.assignedName,
    this.tierName,
    this.checkInTime,
    this.distanceMeters,
  });

  final String assignedName;
  final String? tierName;
  final DateTime? checkInTime;
  final double? distanceMeters;

  factory ScanResultModel.fromJson(Map<String, dynamic> json) {
    return ScanResultModel(
      assignedName: json['assignedName'] as String? ?? '',
      tierName: json['tierName'] as String?,
      checkInTime: DateTime.tryParse(json['checkInTime']?.toString() ?? ''),
      distanceMeters: (json['distanceMeters'] as num?)?.toDouble(),
    );
  }
}