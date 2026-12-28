import 'package:bornocode_task/features/quiz/domain/quiz_attempt.dart';
import 'package:bornocode_task/features/quiz/presentation/question_card.dart';
import 'package:bornocode_task/features/quiz/presentation/quiz_providers.dart';
import 'package:bornocode_task/features/quiz/presentation/quiz_session_notifier.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class QuizResultView extends ConsumerWidget {
  const QuizResultView({
    required this.quizId,
    required this.attempt,
    super.key,
  });

  final String quizId;
  final QuizAttempt attempt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final passed = attempt.passed ?? false;
    final hidden = attempt.questions.every((q) => q.correct == null);
    return PopScope(
      onPopInvokedWithResult: (_, _) {
        // The pages behind show the best result and the attempts used.
        ref.invalidate(quizProvider(quizId));
        ref.invalidate(courseQuizzesProvider);
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Result')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              '${attempt.percent ?? 0}%',
              textAlign: TextAlign.center,
              style: theme.textTheme.displayMedium,
            ),
            Text(
              passed ? 'You passed' : 'Not passed yet',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              '${attempt.score ?? 0} of ${attempt.totalPoints} points',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            Text(
              hidden
                  ? 'Your answers. The solution is hidden for this attempt.'
                  : 'Your answers',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            for (final (i, question) in attempt.questions.indexed)
              QuestionCard(
                number: i + 1,
                question: question,
                selected: attempt.answers[question.id] ?? const {},
              ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              spacing: 12,
              children: [
                if (!passed)
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(64, 48),
                      ),
                      onPressed: () =>
                          ref.invalidate(quizSessionProvider(quizId)),
                      child: const Text('Try again'),
                    ),
                  ),
                Expanded(
                  child: FilledButton(
                    onPressed: () => context.pop(),
                    child: const Text('Done'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
