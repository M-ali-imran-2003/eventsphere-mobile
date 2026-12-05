/// Matches the backend OrderSummaryResponse. The buyer CNIC is intentionally
/// not read: the app does not need it.
class OrderSummaryModel {
  OrderSummaryModel({
    required this.orderId,
    required this.orderReference,
    required this.buyerName,
    required this.buyerEmail,
    required this.buyerPhone,
    required this.totalAmount,
    required this.paymentStatus,
    required this.createdAt,
  });

  final String orderId;
  final String orderReference;
  final String buyerName;
  final String buyerEmail;
  final String buyerPhone;
  final double totalAmount;
  final String paymentStatus; // SUCCESS | FAILED | CANCELLED | REFUNDED
  final DateTime createdAt;

  bool get isPaid => paymentStatus == 'SUCCESS';
  bool get isRefunded => paymentStatus == 'REFUNDED';

  factory OrderSummaryModel.fromJson(Map<String, dynamic> json) {
    return OrderSummaryModel(
      orderId: json['orderId']?.toString() ?? '',
      orderReference: json['orderReference'] as String? ?? '',
      buyerName: json['buyerName'] as String? ?? '',
      buyerEmail: json['buyerEmail'] as String? ?? '',
      buyerPhone: json['buyerPhone'] as String? ?? '',
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0,
      paymentStatus: json['paymentStatus'] as String? ?? '',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}