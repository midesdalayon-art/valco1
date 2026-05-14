import 'admin_order.dart';

class CustomerCheckoutResult {
  const CustomerCheckoutResult({
    required this.order,
    this.orderId,
    this.checkoutUrl,
    this.checkoutSessionId,
    this.paymentId,
    this.paymentMethod,
  });

  final AdminOrder order;
  final int? orderId;
  final String? checkoutUrl;
  final String? checkoutSessionId;
  final int? paymentId;
  final String? paymentMethod;

  bool get requiresExternalCheckout => checkoutUrl != null && checkoutUrl!.isNotEmpty;

  factory CustomerCheckoutResult.fromJson(Map<String, dynamic> json) {
    return CustomerCheckoutResult(
      order: AdminOrder.fromJson(json),
      orderId: json['order_id'] is int
          ? json['order_id'] as int
          : int.tryParse(json['order_id']?.toString() ?? ''),
      checkoutUrl: json['checkout_url']?.toString(),
      checkoutSessionId: json['checkout_session_id']?.toString(),
      paymentId: json['payment_id'] is int
          ? json['payment_id'] as int
          : int.tryParse(json['payment_id']?.toString() ?? ''),
      paymentMethod: json['payment_method']?.toString(),
    );
  }
}
