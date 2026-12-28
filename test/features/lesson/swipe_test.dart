import 'package:bornocode_task/features/lesson/presentation/swipe_to_fullscreen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const video = Key('video');
  late int switches;

  Future<void> open(WidgetTester tester, {required bool isFullscreen}) {
    switches = 0;
    return tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Center(
            child: SwipeToFullscreen(
              isFullscreen: isFullscreen,
              onToggle: () => switches++,
              onVolumeTouched: () {},
              child: const SizedBox(
                key: video,
                width: 320,
                height: 180,
                child: ColoredBox(color: Colors.red),
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('the video follows the finger and goes back after a short pull', (
    tester,
  ) async {
    await open(tester, isFullscreen: false);
    final start = tester.getRect(find.byKey(video));

    final finger = await tester.startGesture(start.center);
    await finger.moveBy(const Offset(0, -20));
    await finger.moveBy(const Offset(0, -40));
    await tester.pump();
    final pulled = tester.getRect(find.byKey(video));
    expect(pulled.top, lessThan(start.top));
    expect(pulled.bottom, greaterThan(start.bottom));
    expect(pulled.left, lessThan(start.left));
    expect(pulled.right, greaterThan(start.right));

    // Held still, so that it is not a flick.
    await tester.pump(const Duration(seconds: 1));
    await finger.moveBy(Offset.zero, timeStamp: const Duration(seconds: 1));
    await finger.up(timeStamp: const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(switches, 0);
    expect(tester.getRect(find.byKey(video)), start);
  });

  testWidgets('up opens full screen, down does nothing', (tester) async {
    await open(tester, isFullscreen: false);
    await tester.fling(find.byKey(video), const Offset(0, 150), 1000);
    expect(switches, 0);
    await tester.fling(find.byKey(video), const Offset(0, -150), 1000);
    expect(switches, 1);
  });

  testWidgets('down leaves full screen, up does nothing', (tester) async {
    await open(tester, isFullscreen: true);
    await tester.fling(find.byKey(video), const Offset(0, -150), 1000);
    expect(switches, 0);
    await tester.fling(find.byKey(video), const Offset(0, 150), 1000);
    expect(switches, 1);
  });
}
