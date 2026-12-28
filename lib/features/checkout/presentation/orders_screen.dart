import 'package:bornocode_task/features/checkout/data/order_repository.dart';
import 'package:bornocode_task/features/checkout/domain/order_status.dart';
import 'package:bornocode_task/shared/format.dart';
import 'package:bornocode_task/shared/message_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(myOrdersProvider);
    final orders = state.value;
    return Scaffold(
      appBar: AppBar(title: const Text('My purchases')),
      body: switch (orders) {
        null when state.hasError => MessageView(
          icon: Icons.cloud_off_outlined,
          title: 'Purchases need internet',
          body: 'Courses you bought still open from My Learning.',
          actionLabel: 'Try again',
          onAction: () => ref.invalidate(myOrdersProvider),
        ),
        null => const Center(child: CircularProgressIndicator()),
        [] => const MessageView(
          icon: Icons.receipt_long_outlined,
          title: 'You have not bought a course yet',
        ),
        _ => ListView.builder(
          itemCount: orders.length,
          itemBuilder: (context, i) {
            final order = orders[i];
            final date = MaterialLocalizations.of(context)
                .formatMediumDate(order.createdAt.toLocal());
            return ListTile(
              title: Text(order.courseTitle),
              subtitle: Text('${formatPrice(order.amount)}  ·  $date'),
              trailing: Text(switch (order.status) {
                OrderStatus.paid => 'Paid',
                OrderStatus.pending => 'Not finished',
                OrderStatus.failed => 'Failed',
                OrderStatus.cancelled => 'Cancelled',
              }),
              onTap: () => context.push('/course/${order.courseId}'),
            );
          },
        ),
      },
    );
  }
}
