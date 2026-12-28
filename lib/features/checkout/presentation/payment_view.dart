import 'package:bornocode_task/features/checkout/presentation/payment_page_notifier.dart';
import 'package:bornocode_task/features/checkout/presentation/payment_page_state.dart';
import 'package:bornocode_task/features/checkout/presentation/payment_web_view_provider.dart';
import 'package:bornocode_task/shared/message_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:webview_flutter/webview_flutter.dart';

class PaymentView extends ConsumerWidget {
  const PaymentView({required this.courseId, super.key});

  final String courseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = ref.watch(paymentPageProvider);
    final controller = ref.watch(paymentWebViewProvider(courseId));
    if (page == PaymentPageState.failed) {
      return MessageView(
        icon: Icons.cloud_off_outlined,
        title: 'The payment page did not load',
        body: 'Check your connection. This page can be opened again safely.',
        actionLabel: 'Load again',
        onAction: () {
          ref.read(paymentPageProvider.notifier).set(PaymentPageState.loading);
          controller.reload();
        },
      );
    }
    return Stack(
      children: [
        WebViewWidget(controller: controller),
        if (page == PaymentPageState.loading) const LinearProgressIndicator(),
      ],
    );
  }
}
