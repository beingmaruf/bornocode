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
  /// Swipes over the video and returns how often full screen was switched.
  Future<int> swipe(
    WidgetTester tester, {
    required bool isFullscreen,
    required double distance,
  }) async {
    VideoPlayerPlatform.instance = FakeVideoPlayer();
    wakelockPlusPlatformInstance = FakeWakelock();
    final playback = LessonPlayback(
      loadSources: () async => [
        PlaybackSource(Uri.parse('https://example.com/a.mp4')),
      ],
      save: (_, {required completed}) async {},
      startAtSeconds: 0,
    );
    addTearDown(playback.dispose);
    final loading = playback.load();
    await tester.pump(const Duration(milliseconds: 1));
    await loading;
    var switches = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: PlayerView(
            playback: playback,
            isAudio: false,
            isFullscreen: isFullscreen,
            showControls: true,
            onToggleFullscreen: () => switches++,
            onTap: () {},
            onControlTouched: () {},
          ),
        ),
      ),
    );
    await tester.fling(find.byType(PlayerView), Offset(0, distance), 1000);
    await tester.pumpAndSettle();
    return switches;
  }

  testWidgets('a swipe up opens full screen, a swipe down does not', (
    tester,
  ) async {
    expect(await swipe(tester, isFullscreen: false, distance: -150), 1);
    expect(await swipe(tester, isFullscreen: false, distance: 150), 0);
  });

  testWidgets('a swipe down leaves full screen, a swipe up does not', (
    tester,
  ) async {
    expect(await swipe(tester, isFullscreen: true, distance: 150), 1);
    expect(await swipe(tester, isFullscreen: true, distance: -150), 0);
  });
}
