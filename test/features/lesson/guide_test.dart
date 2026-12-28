import 'package:bornocode_task/core/database/app_database.dart';
import 'package:bornocode_task/features/courses/data/course_repository.dart';
import 'package:bornocode_task/features/courses/domain/lesson_item.dart';
import 'package:bornocode_task/features/lesson/data/note_repository.dart';
import 'package:bornocode_task/features/lesson/domain/playback_source.dart';
import 'package:bornocode_task/features/lesson/presentation/lesson_playback.dart';
import 'package:bornocode_task/features/lesson/presentation/lesson_playback_provider.dart';
import 'package:bornocode_task/features/lesson/presentation/open_lesson_view.dart';
import 'package:bornocode_task/features/lesson/presentation/player_guide.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'fake_video_player.dart';
import 'fake_wakelock.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeVideoPlayer video;
  late LessonPlayback playback;

  setUp(() {
    video = FakeVideoPlayer();
    VideoPlayerPlatform.instance = video;
    wakelockPlusPlatformInstance = FakeWakelock();
    playback = LessonPlayback(
      loadSources: () async => [
        PlaybackSource(Uri.parse('https://example.com/a.mp4')),
      ],
      save: (_, {required completed}) async {},
      startAtSeconds: 0,
    );
    addTearDown(playback.dispose);
  });

  test('a held video loads but does not play', () async {
    await playback.hold();
    await playback.load(autoplay: true);
    expect(video.calls, isNot(contains('play')));
    await playback.start();
    expect(video.calls.last, 'play');
    await playback.pause();
  });

  test('plays after loading when the guide ended earlier', () async {
    await playback.hold();
    final loading = playback.load();
    await playback.start();
    expect(video.calls, isNot(contains('play')));
    await loading;
    expect(video.calls, contains('play'));
    await playback.pause();
  });

  testWidgets(
    'the first video starts when the guide is over, the next has none',
    (tester) async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      const lesson = Lesson(
        id: 'l1',
        courseId: 'c1',
        title: 'Welcome',
        type: 'video',
        position: 1,
        isPreview: false,
        isLocked: false,
      );
      Widget screen(Key key) => ProviderScope(
        key: key,
        overrides: [
          lessonPlaybackProvider(lesson.id).overrideWithValue(playback),
          courseLessonsProvider(lesson.courseId)
              .overrideWith((ref) => Stream.value(const [])),
          lessonNotesProvider(lesson.id)
              .overrideWith((ref) => Stream.value(const [])),
        ],
        child: const MaterialApp(
          home: OpenLessonView(item: LessonItem(lesson, null)),
        ),
      );
      await tester.pumpWidget(screen(const ValueKey(1)));
      final loading = playback.load();
      await tester.pump(const Duration(milliseconds: 10));
      await loading;
      await tester.pump();
      expect(find.byType(PlayerGuide), findsOneWidget);

      await tester.pump(const Duration(seconds: 3));
      expect(video.calls, isNot(contains('play')));
      expect(find.byType(PlayerGuide), findsOneWidget);

      await tester.pump(const Duration(seconds: 4));
      await tester.pump();
      expect(find.byType(PlayerGuide), findsNothing);
      expect(video.calls.last, 'play');
      expect(playback.positionSeconds, 0);

      await playback.pause();
      video.calls.clear();
      await tester.pumpWidget(screen(const ValueKey(2)));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(PlayerGuide), findsNothing);
      expect(video.calls, isEmpty);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    },
  );
}
