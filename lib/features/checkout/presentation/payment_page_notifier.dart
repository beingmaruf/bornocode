import 'package:bornocode_task/features/checkout/presentation/payment_page_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Loading state of the payment page.
class PaymentPageNotifier extends Notifier<PaymentPageState> {
  @override
  PaymentPageState build() => PaymentPageState.loading;

  void set(PaymentPageState value) => state = value;
}

final paymentPageProvider =
    NotifierProvider.autoDispose<PaymentPageNotifier, PaymentPageState>(
      PaymentPageNotifier.new,
    );
