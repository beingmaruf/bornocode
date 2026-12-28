import 'package:bornocode_task/features/lesson/domain/playback_source.dart';
import 'package:bornocode_task/features/lesson/presentation/controls_notifier.dart';
import 'package:bornocode_task/features/lesson/presentation/fullscreen_notifier.dart';
import 'package:bornocode_task/features/lesson/presentation/lesson_playback.dart';
import 'package:bornocode_task/features/lesson/presentation/lesson_playback_provider.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'fake_video_player.dart';
import 'fake_wakelock.dart';

void main() {
  testWidgets('controls leave while playing and stay while paused', (
    tester,
  ) async {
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

    final container = ProviderContainer(
      overrides: [lessonPlaybackProvider.overrideWith((ref, id) => playback)],
    );
    addTearDown(container.dispose);
    final provider = controlsProvider('lesson');
    container.listen(provider, (_, _) {});
    final controls = container.read(provider.notifier);
    bool visible() => container.read(provider);

    controls.keepOpen();
    await tester.pump(const Duration(seconds: 10));
    expect(visible(), isTrue, reason: 'paused');

    controls.toggle();
    expect(visible(), isFalse, reason: 'a tap hides them to read the picture');

    await playback.toggle();
    controls.toggle();
    await tester.pump(const Duration(seconds: 2));
    controls.keepOpen();
    await tester.pump(const Duration(seconds: 2));
    expect(visible(), isTrue, reason: 'a touch starts the waiting again');
    await tester.pump(const Duration(seconds: 2));
    expect(visible(), isFalse, reason: 'playing');
    await playback.pause();
  });

  testWidgets('leaving full screen turns the phone upright', (tester) async {
    final directions = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemChrome.setPreferredOrientations') {
          directions.add(call.arguments);
        }
        return null;
      },
    );
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.listen(fullscreenProvider, (_, _) {});
    container.read(fullscreenProvider.notifier)
      ..set(true)
      ..set(false);
    await tester.pump();
    expect(directions.last, ['DeviceOrientation.portraitUp']);
  });
}
