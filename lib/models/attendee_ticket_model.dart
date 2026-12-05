/// Matches the backend AllTicketsDTO. The assigned CNIC is intentionally
/// not read: the app does not need it.
class AttendeeTicketModel {
  AttendeeTicketModel({
    required this.ticketId,
    required this.ticketReference,
    required this.orderReference,
    required this.tierName,
    required this.assignedName,
    required this.assignedEmail,
    required this.assignedPhone,
    required this.isCheckedIn,
    this.checkedInTime,
  });

  final String ticketId;
  final String ticketReference;
  final String orderReference;
  final String tierName;
  final String assignedName;
  final String assignedEmail;
  final String assignedPhone;
  final bool isCheckedIn;
  final DateTime? checkedInTime;

  factory AttendeeTicketModel.fromJson(Map<String, dynamic> json) {
    // Lombok names the JSON key "checkedIn"; accept both spellings.
    final checkedIn = json['checkedIn'] ?? json['isCheckedIn'];

    return AttendeeTicketModel(
      ticketId: json['ticketId']?.toString() ?? '',
      ticketReference: json['ticketReference'] as String? ?? '',
      orderReference: json['orderReference'] as String? ?? '',
      tierName: json['tierName'] as String? ?? '',
      assignedName: json['assignedName'] as String? ?? '',
      assignedEmail: json['assignedEmail'] as String? ?? '',
      assignedPhone: json['assignedPhone'] as String? ?? '',
      isCheckedIn: checkedIn == true,
      checkedInTime: DateTime.tryParse(json['checkedInTime']?.toString() ?? ''),
    );
  }
}