/// Matches the backend TicketTier entity.
class TicketTierModel {
  TicketTierModel({
    required this.id,
    required this.eventId,
    required this.tierName,
    required this.price,
    required this.totalCapacity,
    required this.quantitySold,
  });

  final String id;
  final String eventId;
  final String tierName;
  final double price;
  final int totalCapacity;
  final int quantitySold;

  int get remaining => totalCapacity > quantitySold ? totalCapacity - quantitySold : 0;
  bool get isSoldOut => quantitySold >= totalCapacity;
  double get soldFraction =>
      totalCapacity == 0 ? 0 : (quantitySold / totalCapacity).clamp(0.0, 1.0).toDouble();

  factory TicketTierModel.fromJson(Map<String, dynamic> json) {
    return TicketTierModel(
      id: json['id']?.toString() ?? '',
      eventId: json['eventId']?.toString() ?? '',
      tierName: json['tierName'] as String? ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0,
      totalCapacity: (json['totalCapacity'] as num?)?.toInt() ?? 0,
      quantitySold: (json['quantitySold'] as num?)?.toInt() ?? 0,
    );
  }
}