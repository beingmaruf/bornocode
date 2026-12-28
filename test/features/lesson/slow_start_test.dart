import 'dart:async';

import 'package:bornocode_task/features/lesson/domain/playback_source.dart';
import 'package:bornocode_task/features/lesson/presentation/lesson_playback.dart';
import 'package:bornocode_task/features/lesson/presentation/player_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'fake_video_player.dart';
import 'fake_wakelock.dart';

void main() {
  const slowText = 'Your connection is slow. Still loading…';

  Future<LessonPlayback> open(WidgetTester tester, Duration startsAfter) async {
    VideoPlayerPlatform.instance = FakeVideoPlayer()..startsAfter = startsAfter;
    wakelockPlusPlatformInstance = FakeWakelock();
    final playback = LessonPlayback(
      loadSources: () async => [
        PlaybackSource(Uri.parse('https://example.com/long.mp4')),
      ],
      save: (_, {required completed}) async {},
      startAtSeconds: 0,
    );
    addTearDown(playback.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PlayerView(
            playback: playback,
            isAudio: true,
            isFullscreen: false,
            showControls: true,
            onToggleFullscreen: () {},
            tapArea: const SizedBox(),
            onControlTouched: () {},
          ),
        ),
      ),
    );
    unawaited(playback.load());
    await tester.pump();
    return playback;
  }

  testWidgets('a long video may take a minute to start', (tester) async {
    final playback = await open(tester, const Duration(seconds: 60));
    expect(find.text(slowText), findsNothing);

    await tester.pump(const Duration(seconds: 30));
    expect(playback.error, isNull);
    expect(find.text(slowText), findsOneWidget);

    await tester.pump(const Duration(seconds: 31));
    await tester.pump();
    expect(playback.player, isNotNull);
    expect(find.text(slowText), findsNothing);
  });

  testWidgets('a video that never starts can be tried again', (tester) async {
    final playback = await open(tester, const Duration(minutes: 5));
    await tester.pump(const Duration(minutes: 2, seconds: 1));
    // Closing the failed player finishes outside the test's fake clock.
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    expect(playback.error, isNotNull);
    expect(find.text('Try again'), findsOneWidget);
    await tester.pump(const Duration(minutes: 5));
  });
}
