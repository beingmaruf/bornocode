import 'package:bornocode_task/core/database/app_database.dart';
import 'package:bornocode_task/core/network/api_exception.dart';
import 'package:bornocode_task/features/lesson/data/playback_repository.dart';
import 'package:bornocode_task/features/lesson/presentation/lesson_notes.dart';
import 'package:bornocode_task/features/lesson/presentation/lesson_playback.dart';
import 'package:bornocode_task/shared/format.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('resumes at the saved place, but restarts a finished lesson', () {
    const length = Duration(seconds: 30);
    expect(resumePoint(12, length), const Duration(seconds: 12));
    expect(resumePoint(0, length), Duration.zero);
    expect(resumePoint(29, length), Duration.zero);
    expect(resumePoint(500, length), Duration.zero);
  });

  test('a lesson is done near the end, not before', () {
    const length = Duration(minutes: 90);
    expect(isWatched(const Duration(minutes: 80), length), isFalse);
    expect(isWatched(const Duration(minutes: 86), length), isTrue);
    expect(isWatched(Duration.zero, Duration.zero), isFalse);
  });

  test('finds the lightest stream quality', () {
    expect(
      lowestHlsBandwidth(
        '#EXTM3U\n'
        '#EXT-X-STREAM-INF:AVERAGE-BANDWIDTH=1,BANDWIDTH=985600\nv0.m3u8\n'
        '#EXT-X-STREAM-INF:BANDWIDTH=300000,RESOLUTION=426x240\nv1.m3u8\n',
      ),
      300000,
    );
    expect(lowestHlsBandwidth('not a playlist'), isNull);
  });

  test('long lessons show hours', () {
    expect(formatDuration(30), '0:30');
    expect(formatDuration(725), '12:05');
    expect(formatDuration(5400), '1:30:00');
  });

  test('without a connection the lesson explains and can be retried', () async {
    var tries = 0;
    final playback = LessonPlayback(
      loadSources: () async {
        tries++;
        throw const ApiException(
          code: ApiException.offline,
          message: 'No internet connection.',
        );
      },
      save: (_, {required completed}) async {},
      startAtSeconds: 12,
    );
    await playback.load();
    expect(playback.error, 'No internet connection.');
    expect(playback.positionSeconds, 12);
    await playback.load();
    expect(tries, 2);
  });

  testWidgets('a note is saved at the current moment', (tester) async {
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        // Otherwise drift leaves a timer running after the test.
        closeStreamsSynchronously: true,
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          home: Scaffold(
            body: LessonNotes(
              lessonId: 'l1',
              currentSecond: () => 65,
              onOpenAt: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Add note'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Remember this');
    await tester.pump();
    await tester.tap(find.text('Save note'));
    await tester.pumpAndSettle();
    expect(find.text('Remember this'), findsOneWidget);
    expect(find.text('1:05'), findsOneWidget);
    expect(await db.select(db.pendingMutations).get(), hasLength(1));

    await tester.pumpWidget(const SizedBox());
    await db.close();
  });
}
