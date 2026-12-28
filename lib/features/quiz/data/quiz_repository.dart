import 'package:bornocode_task/core/network/api_client.dart';
import 'package:bornocode_task/features/quiz/domain/quiz.dart';
import 'package:bornocode_task/features/quiz/domain/quiz_answers.dart';
import 'package:bornocode_task/features/quiz/domain/quiz_attempt.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Quizzes need a connection: the server keeps the time and the solutions.
class QuizRepository {
  QuizRepository(this._api);

  final ApiClient _api;

  Future<List<Quiz>> forCourse(String courseId) async {
    final data = await _api.get('/courses/$courseId/quizzes') as List;
    return [for (final q in data) Quiz.fromJson(q as Map<String, dynamic>)];
  }

  Future<Quiz> quiz(String id) async =>
      Quiz.fromJson(await _api.get('/quizzes/$id') as Map<String, dynamic>);

  /// Starts an attempt, or returns the one that is still running.
  Future<QuizAttempt> start(String quizId) async =>
      _attempt(await _api.post('/quizzes/$quizId/attempts'));

  Future<QuizAttempt> attempt(String id) async =>
      _attempt(await _api.get('/attempts/$id'));

  Future<void> saveAnswers(String attemptId, QuizAnswers answers) => _api.put(
    '/attempts/$attemptId/answers',
    data: {'answers': quizAnswersToJson(answers)},
  );

  Future<QuizAttempt> submit(String attemptId, QuizAnswers answers) async =>
      _attempt(
        await _api.post(
          '/attempts/$attemptId/submit',
          data: {'answers': quizAnswersToJson(answers)},
        ),
      );

  QuizAttempt _attempt(dynamic data) => QuizAttempt.fromJson(
    data as Map<String, dynamic>,
    receivedAt: DateTime.now(),
  );
}

final quizRepositoryProvider = Provider<QuizRepository>(
  (ref) => QuizRepository(ref.watch(apiClientProvider)),
);
