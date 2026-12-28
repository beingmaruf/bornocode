import 'package:bornocode_task/features/checkout/domain/checkout.dart';
import 'package:bornocode_task/features/checkout/domain/checkout_phase.dart';

class CheckoutState {
  const CheckoutState(this.phase, {this.checkout, this.message});

  final CheckoutPhase phase;

  /// Null until an order exists.
  final Checkout? checkout;
  final String? message;
}
