import 'package:bornocode_task/core/network/api_exception.dart';
import 'package:bornocode_task/features/quiz/data/quiz_repository.dart';
import 'package:bornocode_task/features/quiz/domain/quiz.dart';
import 'package:bornocode_task/features/quiz/domain/quiz_answers.dart';
import 'package:bornocode_task/features/quiz/domain/quiz_attempt.dart';

const _offline = ApiException(
  code: ApiException.offline,
  message: 'No internet connection.',
);

/// A server with one quiz of two questions; the second has several answers.
class FakeQuizRepository implements QuizRepository {
  bool online = true;
  bool timeIsUp = false;
  Duration timeLimit = const Duration(minutes: 5);
  QuizAnswers saved = {};
  int submits = 0;

  QuizAttempt _attempt({required bool submitted}) {
    // The server's clock is years away from the phone's.
    final serverTime = DateTime.utc(2040);
    return QuizAttempt.fromJson({
      'id': 'a1',
      'status': submitted ? 'submitted' : 'in_progress',
      'expiresAt': serverTime.add(timeLimit).toIso8601String(),
      'serverTime': serverTime.toIso8601String(),
      'score': submitted ? 1 : null,
      'totalPoints': 2,
      'percent': submitted ? 50 : null,
      'passed': submitted ? false : null,
      'answers': quizAnswersToJson(saved),
      'questions': [
        for (final id in ['q1', 'q2'])
          {
            'id': id,
            'text': id,
            'options': ['a', 'b', 'c'],
            'isMultiple': id == 'q2',
            'correct': null,
            'explanation': null,
          },
      ],
    }, receivedAt: DateTime.now());
  }

  @override
  Future<QuizAttempt> start(String quizId) async => _attempt(submitted: false);

  @override
  Future<QuizAttempt> attempt(String id) async => _attempt(submitted: timeIsUp);

  @override
  Future<void> saveAnswers(String attemptId, QuizAnswers answers) async {
    if (!online) throw _offline;
    saved = answers;
  }

  @override
  Future<QuizAttempt> submit(String attemptId, QuizAnswers answers) async {
    submits++;
    if (!online) throw _offline;
    if (timeIsUp) {
      throw const ApiException(
        code: 'ATTEMPT_CLOSED',
        message: 'Time is up',
        statusCode: 409,
      );
    }
    saved = answers;
    return _attempt(submitted: true);
  }

  @override
  Future<List<Quiz>> forCourse(String courseId) => throw UnimplementedError();

  @override
  Future<Quiz> quiz(String id) => throw UnimplementedError();
}
