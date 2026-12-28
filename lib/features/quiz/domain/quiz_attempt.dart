import 'package:bornocode_task/features/quiz/domain/quiz_answers.dart';
import 'package:bornocode_task/features/quiz/domain/quiz_question.dart';

class QuizAttempt {
  const QuizAttempt({
    required this.id,
    required this.isSubmitted,
    required this.endsAt,
    required this.score,
    required this.totalPoints,
    required this.percent,
    required this.passed,
    required this.answers,
    required this.questions,
  });

  /// [receivedAt] is this phone's time. The end is moved by the difference with
  /// the server's clock, so a wrong clock on the phone does not matter.
  factory QuizAttempt.fromJson(
    Map<String, dynamic> json, {
    required DateTime receivedAt,
  }) {
    final expires = json['expiresAt'] as String?;
    final serverTime = DateTime.parse(json['serverTime'] as String);
    return QuizAttempt(
      id: json['id'] as String,
      isSubmitted: json['status'] == 'submitted',
      endsAt: expires == null
          ? null
          : receivedAt.add(DateTime.parse(expires).difference(serverTime)),
      score: json['score'] as int?,
      totalPoints: json['totalPoints'] as int,
      percent: json['percent'] as int?,
      passed: json['passed'] as bool?,
      answers: quizAnswersFromJson(json['answers'] as List),
      questions: [
        for (final q in json['questions'] as List)
          QuizQuestion.fromJson(q as Map<String, dynamic>),
      ],
    );
  }

  final String id;
  final bool isSubmitted;

  /// In this phone's time. Null when there is no time limit.
  final DateTime? endsAt;
  final int? score;
  final int totalPoints;
  final int? percent;
  final bool? passed;
  final QuizAnswers answers;
  final List<QuizQuestion> questions;
}
