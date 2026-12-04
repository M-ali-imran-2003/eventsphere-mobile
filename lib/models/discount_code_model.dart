/// Matches the backend DiscountCode entity.
class DiscountCodeModel {
  DiscountCodeModel({
    required this.id,
    required this.eventId,
    required this.code,
    required this.discountValue,
    required this.maxUses,
    required this.timesUsed,
    required this.isActive,
    required this.validUntil,
  });

  final String id;
  final String eventId;
  final String code;
  final double discountValue; // percentage, 1 to 100
  final int maxUses;
  final int timesUsed;
  final bool isActive; // backend status == ACTIVE
  final DateTime validUntil;

  bool get isExpired => validUntil.isBefore(DateTime.now());
  bool get isUsedUp => timesUsed >= maxUses;
  int get usesLeft => maxUses > timesUsed ? maxUses - timesUsed : 0;

  String get percentLabel {
    final text = discountValue % 1 == 0
        ? discountValue.toStringAsFixed(0)
        : discountValue.toString();
    return '$text% off';
  }

  factory DiscountCodeModel.fromJson(Map<String, dynamic> json) {
    return DiscountCodeModel(
      id: json['id']?.toString() ?? '',
      eventId: json['eventId']?.toString() ?? '',
      code: json['code'] as String? ?? '',
      discountValue: (json['discountValue'] as num?)?.toDouble() ?? 0,
      maxUses: (json['maxUses'] as num?)?.toInt() ?? 0,
      timesUsed: (json['timesUsed'] as num?)?.toInt() ?? 0,
      isActive: json['status'] == 'ACTIVE',
      validUntil: DateTime.tryParse(json['validUntil']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}