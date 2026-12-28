import 'package:bornocode_task/features/lesson/data/device_levels.dart';
import 'package:bornocode_task/features/lesson/domain/device_level.dart';
import 'package:bornocode_task/features/lesson/domain/playback_source.dart';
import 'package:bornocode_task/features/lesson/presentation/guide_notifier.dart';
import 'package:bornocode_task/features/lesson/presentation/lesson_playback.dart';
import 'package:bornocode_task/features/lesson/presentation/player_guide.dart';
import 'package:bornocode_task/features/lesson/presentation/player_hint_view.dart';
import 'package:bornocode_task/features/lesson/presentation/player_tap_area.dart';
import 'package:bornocode_task/features/lesson/presentation/player_view.dart';
import 'package:bornocode_task/features/lesson/presentation/swipe_to_fullscreen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'fake_device_levels.dart';
import 'fake_video_player.dart';
import 'fake_wakelock.dart';

void main() {
  late FakeVideoPlayer video;
  late FakeDeviceLevels levels;
  late LessonPlayback playback;
  late int switches;
  late int taps;

  Future<void> open(WidgetTester tester, {required bool isFullscreen}) async {
    video = FakeVideoPlayer();
    VideoPlayerPlatform.instance = video;
    wakelockPlusPlatformInstance = FakeWakelock();
    levels = FakeDeviceLevels();
    switches = 0;
    taps = 0;
    playback = LessonPlayback(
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
    video.seeks.clear();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [deviceLevelsProvider.overrideWithValue(levels)],
        child: MaterialApp(
          home: Center(
            child: SwipeToFullscreen(
              isFullscreen: isFullscreen,
              onToggle: () => switches++,
              onVolumeTouched: () => playback.setMuted(false),
              child: PlayerView(
                playback: playback,
                isAudio: false,
                isFullscreen: isFullscreen,
                showControls: true,
                onToggleFullscreen: () {},
                tapArea: PlayerTapArea(playback: playback, onTap: () => taps++),
                overlays: const [PlayerHintView()],
                onControlTouched: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
  }

  /// A place on the video: 0 is the left edge, 1 the right edge.
  Offset at(WidgetTester tester, double x) {
    final box = tester.getRect(find.byType(PlayerView));
    return Offset(box.left + box.width * x, box.top + box.height * 0.3);
  }

  Future<void> slide(WidgetTester tester, double x, double distance) async {
    final finger = await tester.startGesture(at(tester, x));
    for (var i = 0; i < 10; i++) {
      await finger.moveBy(Offset(0, distance / 10));
      await tester.pump(const Duration(milliseconds: 20));
    }
    await finger.up();
    // The first frame starts the way back, the second one ends it.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> doubleTap(WidgetTester tester, double x) async {
    await tester.tapAt(at(tester, x));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tapAt(at(tester, x));
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('in full screen the sides change brightness and volume', (
    tester,
  ) async {
    await open(tester, isFullscreen: true);
    await playback.setMuted(true);

    await slide(tester, 0.1, 150);
    expect(levels.values[DeviceLevel.brightness], lessThan(0.5));
    expect(levels.values[DeviceLevel.volume], 0.5);

    await slide(tester, 0.9, -150);
    expect(levels.values[DeviceLevel.volume], greaterThan(0.5));
    expect(playback.isMuted, isFalse);
    expect(find.textContaining('%'), findsOneWidget);
    expect(switches, 0);

    await slide(tester, 0.5, 200);
    expect(switches, 1, reason: 'the middle leaves full screen');

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    expect(levels.wasReset, isTrue);
  });

  testWidgets('in the normal view every side opens full screen', (
    tester,
  ) async {
    await open(tester, isFullscreen: false);
    await slide(tester, 0.1, -200);
    await slide(tester, 0.9, -200);
    expect(switches, 2);
    expect(levels.values.values, everyElement(0.5));
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('double taps skip and pause, a single tap shows the buttons', (
    tester,
  ) async {
    await open(tester, isFullscreen: false);
    await doubleTap(tester, 0.9);
    expect(video.seeks.last, const Duration(seconds: 10));
    expect(find.text('+10 s'), findsOneWidget);
    await doubleTap(tester, 0.1);
    expect(video.seeks.last, Duration.zero);
    await doubleTap(tester, 0.5);
    expect(video.calls.last, 'play');
    expect(taps, 0);

    await tester.tapAt(at(tester, 0.5));
    await tester.pump(const Duration(milliseconds: 400));
    expect(taps, 1);
    await playback.pause();
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('the middle buttons make room for the loading circle', (
    tester,
  ) async {
    await open(tester, isFullscreen: false);
    double shown(Finder finder) => tester
        .widget<Opacity>(
          find.ancestor(of: finder, matching: find.byType(Opacity)).first,
        )
        .opacity;
    final circle = find.byType(CircularProgressIndicator);
    expect(shown(find.byIcon(Icons.play_arrow)), 1);
    expect(shown(circle), 0);

    video.send(VideoEventType.bufferingStart);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(shown(find.byIcon(Icons.play_arrow)), 0);
    expect(shown(circle), 1);
  });

  testWidgets('the guide fits a small phone with large letters', (
    tester,
  ) async {
    var closed = 0;
    for (final (size, isFullscreen) in [
      (const Size(320, 180), false),
      (const Size(568, 320), true),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: Material(
              child: Center(
                child: SizedBox.fromSize(
                  size: size,
                  child: PlayerGuide(
                    isFullscreen: isFullscreen,
                    onClose: () => closed++,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Got it'));
    }
    expect(closed, 2);
    await tester.pump(PlayerGuide.length + const Duration(milliseconds: 100));
    expect(closed, 3, reason: 'it also closes by itself');
  });

  test('the guide is shown once for each view', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final first = ProviderContainer();
    addTearDown(first.dispose);
    expect(await first.read(guideProvider(false).future), isTrue);
    await first.read(guideProvider(false).notifier).close();

    final later = ProviderContainer();
    addTearDown(later.dispose);
    expect(await later.read(guideProvider(false).future), isFalse);
    expect(await later.read(guideProvider(true).future), isTrue);
  });
}
