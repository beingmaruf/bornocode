import 'package:bornocode_task/core/database/app_database.dart';
import 'package:bornocode_task/core/network/api_exception.dart';
import 'package:bornocode_task/features/lesson/presentation/lesson_notes.dart';
import 'package:bornocode_task/features/lesson/presentation/lesson_playback.dart';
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
