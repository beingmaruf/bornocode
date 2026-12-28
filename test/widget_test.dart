import 'package:bornocode_task/app/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('bottom navigation switches between tabs', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: BornoLearnApp()));
    await tester.pumpAndSettle();
    expect(find.text('Nothing to continue yet.'), findsOneWidget);

    await tester.tap(find.text('My Learning'));
    await tester.pumpAndSettle();
    expect(find.text('You have no courses yet.'), findsOneWidget);
  });
}
