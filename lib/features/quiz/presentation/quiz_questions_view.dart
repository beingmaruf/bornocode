import 'package:bornocode_task/features/quiz/domain/quiz_session.dart';
import 'package:bornocode_task/features/quiz/presentation/answer_save_label.dart';
import 'package:bornocode_task/features/quiz/presentation/question_card.dart';
import 'package:bornocode_task/features/quiz/presentation/quiz_countdown.dart';
import 'package:bornocode_task/features/quiz/presentation/quiz_session_notifier.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class QuizQuestionsView extends ConsumerWidget {
  const QuizQuestionsView({
    required this.quizId,
    required this.session,
    super.key,
  });

  final String quizId;
  final QuizSession session;

  Future<void> _submit(BuildContext context, WidgetRef ref) async {
    final notifier = ref.read(quizSessionProvider(quizId).notifier);
    final unanswered = session.unanswered;
    if (unanswered > 0) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Submit now?'),
          content: Text(
            unanswered == 1
                ? '1 question has no answer.'
                : '$unanswered questions have no answer.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Submit'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Keep answering'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    await notifier.submit();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attempt = session.attempt;
    final notifier = ref.read(quizSessionProvider(quizId).notifier);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: attempt.endsAt == null
            ? const Text('Quiz')
            : QuizCountdown(endsAt: attempt.endsAt!),
        actions: [
          AnswerSaveLabel(state: session.saveState),
          const SizedBox(width: 16),
        ],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: attempt.questions.length,
        itemBuilder: (_, i) {
          final question = attempt.questions[i];
          return QuestionCard(
            number: i + 1,
            question: question,
            selected: session.answers[question.id] ?? const {},
            onChoose: session.isSubmitting
                ? null
                : (option) => notifier.choose(question.id, option),
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (session.submitError != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    '${session.submitError} Your answers are safe.',
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              FilledButton(
                onPressed: session.isSubmitting
                    ? null
                    : () => _submit(context, ref),
                child: Text(session.isSubmitting ? 'Submitting…' : 'Submit'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
