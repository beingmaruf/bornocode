import 'package:bornocode_task/core/network/api_exception.dart';
import 'package:bornocode_task/features/checkout/data/order_repository.dart';
import 'package:bornocode_task/features/checkout/domain/checkout.dart';
import 'package:bornocode_task/features/checkout/domain/order.dart';
import 'package:bornocode_task/features/checkout/domain/order_status.dart';

class FakeOrderRepository implements OrderRepository {
  bool online = true;
  int created = 0;
  int checks = 0;
  OrderStatus status = OrderStatus.pending;

  /// The payment company tells the server only after this many checks.
  int paidAfterChecks = -1;

  Order get _order => Order(
    id: 'o1',
    courseId: 'c1',
    courseTitle: 'Course',
    amount: 500,
    status: status,
    createdAt: DateTime(2026),
  );

  void _connect() {
    if (!online) {
      throw const ApiException(
        code: ApiException.offline,
        message: 'No internet connection.',
      );
    }
  }

  @override
  Future<Checkout> checkout(String courseId) async {
    _connect();
    created++;
    return Checkout(order: _order, paymentUrl: Uri.parse('https://pay'));
  }

  @override
  Future<Order> order(String id) async {
    checks++;
    _connect();
    if (checks == paidAfterChecks) status = OrderStatus.paid;
    return _order;
  }

  @override
  Future<List<Order>> myOrders() async {
    _connect();
    return created == 0 && status == OrderStatus.pending ? [] : [_order];
  }
}
