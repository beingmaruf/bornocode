enum CheckoutPhase {
  preparing,
  paying,
  confirming,
  paid,

  /// The payment failed or was cancelled.
  notPaid,

  /// The server has not heard from the payment company, or cannot be reached.
  unconfirmed,

  /// The payment never started.
  failedToStart,
}
