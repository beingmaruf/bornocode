import 'dart:async';

import 'package:bornocode_task/core/network/api_exception.dart';
import 'package:bornocode_task/core/sync/sync_engine.dart';
import 'package:bornocode_task/features/checkout/data/order_repository.dart';
import 'package:bornocode_task/features/checkout/domain/checkout.dart';
import 'package:bornocode_task/features/checkout/domain/checkout_phase.dart';
import 'package:bornocode_task/features/checkout/domain/checkout_state.dart';
import 'package:bornocode_task/features/checkout/domain/order_status.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Pause between two looks at the order.
final orderCheckDelayProvider = Provider((ref) => const Duration(seconds: 2));

/// Buys one course. Only the order on the server decides whether it is paid;
/// the payment page is never trusted.
class CheckoutNotifier extends Notifier<CheckoutState> {
  CheckoutNotifier(this.courseId);

  static const _orderChecks = 6;

  final String courseId;

  @override
  CheckoutState build() {
    unawaited(Future.microtask(start));
    return const CheckoutState(CheckoutPhase.preparing);
  }

  Future<void> start() async {
    if (!ref.mounted) return;
    state = const CheckoutState(CheckoutPhase.preparing);
    final orders = ref.read(orderRepositoryProvider);
    try {
      // An earlier payment may have gone through after the app was closed.
      // Without this check the student could pay twice.
      final earlier = await orders.myOrders();
      if (!ref.mounted) return;
      final alreadyPaid = earlier.any(
        (o) => o.courseId == courseId && o.status == OrderStatus.paid,
      );
      if (alreadyPaid) return await _unlock(null);

      final checkout = await orders.checkout(courseId);
      if (!ref.mounted) return;
      state = CheckoutState(CheckoutPhase.paying, checkout: checkout);
    } on ApiException catch (e) {
      if (!ref.mounted) return;
      if (e.code == 'ALREADY_ENROLLED') return _unlock(null);
      state = CheckoutState(CheckoutPhase.failedToStart, message: e.message);
    }
  }

  /// Called when the payment page is finished or closed, and to check again.
  Future<void> confirm() async {
    final checkout = state.checkout;
    if (checkout == null || state.phase == CheckoutPhase.confirming) return;
    state = CheckoutState(CheckoutPhase.confirming, checkout: checkout);
    final orders = ref.read(orderRepositoryProvider);
    final delay = ref.read(orderCheckDelayProvider);
    for (var i = 0; i < _orderChecks; i++) {
      if (i > 0) await Future<void>.delayed(delay);
      if (!ref.mounted) return;
      try {
        final order = await orders.order(checkout.order.id);
        if (!ref.mounted) return;
        switch (order.status) {
          case OrderStatus.paid:
            return await _unlock(checkout);
          case OrderStatus.failed || OrderStatus.cancelled:
            state = CheckoutState(CheckoutPhase.notPaid, checkout: checkout);
            return;
          case OrderStatus.pending:
            break;
        }
      } on ApiException catch (e) {
        if (!e.isRetryable) break;
      }
    }
    if (ref.mounted) {
      state = CheckoutState(CheckoutPhase.unconfirmed, checkout: checkout);
    }
  }

  /// Sync brings the enrollment and the unlocked lessons to the phone.
  Future<void> _unlock(Checkout? checkout) async {
    state = CheckoutState(CheckoutPhase.confirming, checkout: checkout);
    await ref.read(syncEngineProvider).sync();
    if (ref.mounted) {
      state = CheckoutState(CheckoutPhase.paid, checkout: checkout);
    }
  }
}

final checkoutProvider = NotifierProvider.autoDispose
    .family<CheckoutNotifier, CheckoutState, String>(CheckoutNotifier.new);
