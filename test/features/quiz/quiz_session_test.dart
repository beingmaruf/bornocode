import 'package:bornocode_task/core/database/app_database.dart';
import 'package:bornocode_task/features/quiz/data/quiz_repository.dart';
import 'package:bornocode_task/features/quiz/domain/answer_save_state.dart';
import 'package:bornocode_task/features/quiz/domain/quiz_session.dart';
import 'package:bornocode_task/features/quiz/presentation/quiz_session_notifier.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_quiz_repository.dart';

void main() {
  late AppDatabase db;
  late FakeQuizRepository server;
  final provider = quizSessionProvider('quiz');

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    server = FakeQuizRepository();
  });

  tearDown(() => db.close());

  /// Opening the quiz page of a freshly started app.
  Future<ProviderContainer> open() async {
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        quizRepositoryProvider.overrideWithValue(server),
      ],
    );
    addTearDown(container.dispose);
    container.listen(provider, (_, _) {});
    await container.read(provider.future);
    return container;
  }

  QuizSession session(ProviderContainer c) => c.read(provider).requireValue;

  Future<void> waitFor(bool Function() done) async {
    for (var i = 0; i < 100 && !done(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect(done(), isTrue);
  }

  test('single choice replaces, multiple choice toggles, then saves', () async {
    final app = await open();
    final quiz = app.read(provider.notifier);
    await quiz.choose('q1', 0);
    await quiz.choose('q1', 1);
    await quiz.choose('q2', 0);
    await quiz.choose('q2', 2);
    await quiz.choose('q2', 0);
    expect(session(app).answers, {
      'q1': {1},
      'q2': {2},
    });
    await waitFor(() => session(app).saveState == AnswerSaveState.saved);
    expect(server.saved, session(app).answers);
    expect(await db.select(db.quizDrafts).get(), isEmpty);
  });

  test('answers given offline survive closing the app', () async {
    final first = await open();
    server.online = false;
    await first.read(provider.notifier).choose('q1', 2);
    await waitFor(
      () => session(first).saveState == AnswerSaveState.onPhoneOnly,
    );
    first.dispose();
    expect(server.saved, isEmpty);

    server.online = true;
    final second = await open();
    expect(session(second).answers['q1'], {2});
    await waitFor(() => server.saved.isNotEmpty);
    expect(server.saved['q1'], {2});
  });

  test('a failed submit keeps the answers and can be repeated', () async {
    final app = await open();
    await app.read(provider.notifier).choose('q1', 1);
    server.online = false;
    await app.read(provider.notifier).submit();
    expect(session(app).submitError, 'No internet connection.');
    expect(session(app).answers['q1'], {1});

    server.online = true;
    await app.read(provider.notifier).submit();
    expect(session(app).attempt.isSubmitted, isTrue);
    expect(await db.select(db.quizDrafts).get(), isEmpty);
  });

  test('when time runs out the result appears by itself', () async {
    server
      ..timeLimit = const Duration(milliseconds: 100)
      ..timeIsUp = true;
    final app = await open();
    await waitFor(() => session(app).attempt.isSubmitted);
    expect(server.submits, 1);
  });

  test('the countdown ignores a wrong clock on the phone', () async {
    final app = await open();
    final attempt = session(app).attempt;
    final left = attempt.endsAt!.difference(DateTime.now());
    expect(left.inSeconds, inInclusiveRange(295, 300));
  });
}
