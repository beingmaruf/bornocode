import 'package:bornocode_task/core/network/api_client.dart';
import 'package:bornocode_task/features/checkout/domain/checkout.dart';
import 'package:bornocode_task/features/checkout/domain/order.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class OrderRepository {
  OrderRepository(this._api);

  final ApiClient _api;

  /// Creates a new order every time, so check [myOrders] first.
  Future<Checkout> checkout(String courseId) async => Checkout.fromJson(
    await _api.post('/courses/$courseId/checkout') as Map<String, dynamic>,
  );

  Future<Order> order(String id) async =>
      Order.fromJson(await _api.get('/orders/$id') as Map<String, dynamic>);

  Future<List<Order>> myOrders() async {
    final data = await _api.get('/me/orders', query: {'limit': 50}) as List;
    return [for (final o in data) Order.fromJson(o as Map<String, dynamic>)];
  }
}

final orderRepositoryProvider = Provider<OrderRepository>(
  (ref) => OrderRepository(ref.watch(apiClientProvider)),
);

final myOrdersProvider = FutureProvider.autoDispose<List<Order>>(
  (ref) => ref.watch(orderRepositoryProvider).myOrders(),
);
