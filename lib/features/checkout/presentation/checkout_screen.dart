import 'package:bornocode_task/features/checkout/domain/checkout_phase.dart';
import 'package:bornocode_task/features/checkout/presentation/checkout_notifier.dart';
import 'package:bornocode_task/features/checkout/presentation/payment_view.dart';
import 'package:bornocode_task/shared/message_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class CheckoutScreen extends ConsumerWidget {
  const CheckoutScreen({required this.courseId, super.key});

  final String courseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(checkoutProvider(courseId));
    final notifier = ref.read(checkoutProvider(courseId).notifier);
    final isPaying = state.phase == CheckoutPhase.paying;
    return PopScope(
      // Leaving the payment page checks the order first: the student may
      // already have paid.
      canPop: !isPaying,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) notifier.confirm();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Buy course')),
        body: switch (state.phase) {
          CheckoutPhase.preparing => const Center(
            child: CircularProgressIndicator(),
          ),
          CheckoutPhase.paying => PaymentView(courseId: courseId),
          CheckoutPhase.confirming => const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Checking your payment'),
              ],
            ),
          ),
          CheckoutPhase.paid => MessageView(
            icon: Icons.check_circle_outline,
            title: 'The course is yours',
            body: 'You can find it in My Learning at any time.',
            actionLabel: 'Go to the course',
            onAction: () => context.pop(),
          ),
          CheckoutPhase.notPaid => MessageView(
            icon: Icons.cancel_outlined,
            title: 'The payment was not completed',
            actionLabel: 'Try again',
            onAction: notifier.start,
          ),
          CheckoutPhase.unconfirmed => MessageView(
            icon: Icons.hourglass_empty,
            title: 'Your payment is not confirmed yet',
            body:
                'If you have paid, please do not pay again. The course opens '
                'by itself as soon as the payment arrives.',
            actionLabel: 'Check again',
            onAction: notifier.confirm,
          ),
          CheckoutPhase.failedToStart => MessageView(
            icon: Icons.cloud_off_outlined,
            title: 'Could not start the payment',
            body: '${state.message ?? ''} You have not been charged.'.trim(),
            actionLabel: 'Try again',
            onAction: notifier.start,
          ),
        },
      ),
    );
  }
}
