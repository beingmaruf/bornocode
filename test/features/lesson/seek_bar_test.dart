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
  testWidgets('the circle shows only while seeking, and the video jumps once', (
    tester,
  ) async {
    final video = FakeVideoPlayer();
    VideoPlayerPlatform.instance = video;
    wakelockPlusPlatformInstance = FakeWakelock();
    final playback = LessonPlayback(
      loadSources: () async => [
        PlaybackSource(Uri.parse('https://example.com/a.mp4')),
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
    final loading = playback.load();
    await tester.pump(const Duration(milliseconds: 1));
    await loading;
    await tester.pump();
    video.seeks.clear();

    final bar = find.byType(Slider);
    expect(bar, isNot(paints..circle()));

    final finger = await tester.startGesture(tester.getCenter(bar));
    for (var i = 0; i < 5; i++) {
      await finger.moveBy(const Offset(20, 0));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(bar, paints..circle());
    expect(playback.shownSeconds, greaterThan(15));
    expect(video.seeks, isEmpty);

    await finger.up();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(video.seeks, hasLength(1));
    expect(bar, isNot(paints..circle()));
  });
}
