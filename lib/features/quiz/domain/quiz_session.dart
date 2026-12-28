import 'package:bornocode_task/features/quiz/domain/answer_save_state.dart';
import 'package:bornocode_task/features/quiz/domain/quiz_answers.dart';
import 'package:bornocode_task/features/quiz/domain/quiz_attempt.dart';

/// A quiz being taken: the attempt and what the student has chosen so far.
class QuizSession {
  const QuizSession({
    required this.attempt,
    required this.answers,
    this.saveState = AnswerSaveState.saved,
    this.isSubmitting = false,
    this.submitError,
  });

  final QuizAttempt attempt;
  final QuizAnswers answers;
  final AnswerSaveState saveState;
  final bool isSubmitting;
  final String? submitError;

  int get unanswered =>
      attempt.questions.where((q) => answers[q.id]?.isEmpty ?? true).length;

  QuizSession copyWith({
    QuizAnswers? answers,
    AnswerSaveState? saveState,
    bool? isSubmitting,
    String? Function()? submitError,
  }) => QuizSession(
    attempt: attempt,
    answers: answers ?? this.answers,
    saveState: saveState ?? this.saveState,
    isSubmitting: isSubmitting ?? this.isSubmitting,
    submitError: submitError == null ? this.submitError : submitError(),
  );
}
