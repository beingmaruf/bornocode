import 'package:bornocode_task/features/checkout/domain/order.dart';

/// A new order and the page where it is paid.
class Checkout {
  const Checkout({required this.order, required this.paymentUrl});

  factory Checkout.fromJson(Map<String, dynamic> json) => Checkout(
    order: Order.fromJson(json['order'] as Map<String, dynamic>),
    paymentUrl: Uri.parse(json['paymentUrl'] as String),
  );

  final Order order;
  final Uri paymentUrl;
}
