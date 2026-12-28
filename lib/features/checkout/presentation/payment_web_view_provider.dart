import 'package:bornocode_task/features/checkout/presentation/checkout_notifier.dart';
import 'package:bornocode_task/features/checkout/presentation/payment_page_notifier.dart';
import 'package:bornocode_task/features/checkout/presentation/payment_page_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:webview_flutter/webview_flutter.dart';

bool isPaymentResult(String url) =>
    Uri.tryParse(url)?.path.endsWith('/payments/result') ?? false;

/// The web page where the student pays for a course.
final paymentWebViewProvider = Provider.autoDispose
    .family<WebViewController, String>((ref, courseId) {
      final checkout = ref.read(checkoutProvider(courseId)).checkout!;
      final page = ref.watch(paymentPageProvider.notifier);
      final purchase = ref.watch(checkoutProvider(courseId).notifier);
      void show(PaymentPageState value) {
        if (ref.mounted) page.set(value);
      }

      // Reported in more than one way, because redirects after a form are not
      // always announced before they load.
      void finishAt(String? url) {
        if (ref.mounted && url != null && isPaymentResult(url)) {
          purchase.confirm();
        }
      }

      return WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setNavigationDelegate(
          NavigationDelegate(
            onNavigationRequest: (request) {
              if (!isPaymentResult(request.url)) {
                return NavigationDecision.navigate;
              }
              finishAt(request.url);
              return NavigationDecision.prevent;
            },
            onPageStarted: finishAt,
            onUrlChange: (change) => finishAt(change.url),
            onPageFinished: (_) {
              if (ref.mounted &&
                  ref.read(paymentPageProvider) == PaymentPageState.loading) {
                show(PaymentPageState.ready);
              }
            },
            onWebResourceError: (error) {
              if (error.isForMainFrame ?? false) show(PaymentPageState.failed);
            },
          ),
        )
        ..loadRequest(checkout.paymentUrl);
    });
