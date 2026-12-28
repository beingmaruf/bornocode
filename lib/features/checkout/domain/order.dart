import 'package:bornocode_task/features/checkout/domain/order_status.dart';

class Order {
  const Order({
    required this.id,
    required this.courseId,
    required this.courseTitle,
    required this.amount,
    required this.status,
    required this.createdAt,
  });

  factory Order.fromJson(Map<String, dynamic> json) => Order(
    id: json['id'] as String,
    courseId: json['courseId'] as String,
    courseTitle: json['courseTitle'] as String,
    amount: json['amount'] as int,
    status: OrderStatus.values.byName(json['status'] as String),
    createdAt: DateTime.parse(json['createdAt'] as String),
  );

  final String id;
  final String courseId;
  final String courseTitle;
  final int amount;
  final OrderStatus status;
  final DateTime createdAt;
}
