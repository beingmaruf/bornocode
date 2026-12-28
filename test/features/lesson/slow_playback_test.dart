import 'package:bornocode_task/features/lesson/domain/playback_source.dart';
import 'package:bornocode_task/features/lesson/presentation/lesson_playback.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'fake_video_player.dart';
import 'fake_wakelock.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeVideoPlayer video;
  late FakeWakelock wakelock;
  late LessonPlayback playback;
  late List<int> saved;

  setUp(() async {
    video = FakeVideoPlayer();
    VideoPlayerPlatform.instance = video;
    wakelock = FakeWakelock();
    wakelockPlusPlatformInstance = wakelock;
    saved = [];
    playback = LessonPlayback(
      loadSources: () async => [
        PlaybackSource(Uri.parse('https://example.com/a.mp4')),
      ],
      save: (position, {required completed}) async => saved.add(position),
      startAtSeconds: 0,
    );
    await playback.load(autoplay: true);
  });

  tearDown(() => playback.dispose());

  void runOutOfData() {
    video
      ..send(VideoEventType.bufferingStart)
      ..send(VideoEventType.isPlayingStateUpdate, isPlaying: false);
  }

  test('waiting for a slow connection is not shown as paused', () {
    runOutOfData();
    expect(playback.isWaiting, isTrue);
    expect(playback.isActive, isTrue);
    expect(wakelock.isOn, isTrue, reason: 'the screen must stay on');

    video
      ..send(VideoEventType.bufferingEnd)
      ..send(VideoEventType.isPlayingStateUpdate, isPlaying: true);
    expect(playback.isWaiting, isFalse);
    expect(playback.isActive, isTrue);
  });

  test('the student can pause while waiting', () async {
    runOutOfData();
    await playback.toggle();
    expect(video.calls.last, 'pause');
    expect(playback.isActive, isFalse);
    expect(wakelock.isOn, isFalse);
  });

  test('the seek bar knows how much has arrived', () {
    expect(playback.loadedSeconds, 0);
    video.sendLoaded(const Duration(seconds: 12));
    expect(playback.loadedSeconds, 12);
  });

  test('a pause made by the phone, such as a call, is a pause', () {
    video.send(VideoEventType.isPlayingStateUpdate, isPlaying: false);
    expect(playback.isActive, isFalse);
    expect(wakelock.isOn, isFalse);
  });
}
