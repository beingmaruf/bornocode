import 'package:bornocode_task/core/database/app_database.dart';
import 'package:bornocode_task/features/checkout/data/order_repository.dart';
import 'package:bornocode_task/features/checkout/domain/checkout_phase.dart';
import 'package:bornocode_task/features/checkout/domain/order_status.dart';
import 'package:bornocode_task/features/checkout/presentation/checkout_notifier.dart';
import 'package:bornocode_task/features/checkout/presentation/payment_web_view_provider.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_order_repository.dart';

void main() {
  late AppDatabase db;
  late FakeOrderRepository server;
  late ProviderContainer app;
  final provider = checkoutProvider('c1');

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    server = FakeOrderRepository();
    app = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        orderRepositoryProvider.overrideWithValue(server),
        orderCheckDelayProvider.overrideWithValue(Duration.zero),
      ],
    );
  });

  tearDown(() async {
    app.dispose();
    await db.close();
  });

  CheckoutPhase phase() => app.read(provider).phase;

  Future<void> open() async {
    app.listen(provider, (_, _) {});
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }

  test('waits for the server when the payment is confirmed late', () async {
    server.paidAfterChecks = 3;
    await open();
    expect(phase(), CheckoutPhase.paying);
    await app.read(provider.notifier).confirm();
    expect(phase(), CheckoutPhase.paid);
    expect(server.checks, 3);
  });

  test('a course that is already paid never creates another order', () async {
    server.status = OrderStatus.paid;
    await open();
    expect(phase(), CheckoutPhase.paid);
    expect(server.created, 0);
  });

  test('a lost connection after paying is unconfirmed, not failed', () async {
    await open();
    server.online = false;
    await app.read(provider.notifier).confirm();
    expect(phase(), CheckoutPhase.unconfirmed);

    server
      ..online = true
      ..status = OrderStatus.paid;
    await app.read(provider.notifier).confirm();
    expect(phase(), CheckoutPhase.paid);
    expect(server.created, 1);
  });

  test('a cancelled payment can be started again', () async {
    await open();
    server.status = OrderStatus.cancelled;
    await app.read(provider.notifier).confirm();
    expect(phase(), CheckoutPhase.notPaid);
    await app.read(provider.notifier).start();
    expect(phase(), CheckoutPhase.paying);
  });

  test('recognises only the result page', () {
    expect(isPaymentResult('https://h/api/v1/payments/result?s=1'), isTrue);
    expect(isPaymentResult('https://h/api/v1/payments/mock/1'), isFalse);
    expect(isPaymentResult('https://h/?next=/payments/result'), isFalse);
  });
}
