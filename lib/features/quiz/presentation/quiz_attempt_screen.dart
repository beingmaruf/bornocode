import 'package:bornocode_task/core/network/api_exception.dart';
import 'package:bornocode_task/features/quiz/presentation/quiz_questions_view.dart';
import 'package:bornocode_task/features/quiz/presentation/quiz_result_view.dart';
import 'package:bornocode_task/features/quiz/presentation/quiz_session_notifier.dart';
import 'package:bornocode_task/shared/message_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class QuizAttemptScreen extends ConsumerWidget {
  const QuizAttemptScreen({required this.quizId, super.key});

  final String quizId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(quizSessionProvider(quizId));
    if (state.isLoading) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final session = state.value;
    if (session == null) {
      final error = state.error;
      final canRetry = error is! ApiException || error.isRetryable;
      return Scaffold(
        appBar: AppBar(),
        body: MessageView(
          icon: Icons.error_outline,
          title: 'Could not start the quiz',
          body: error is ApiException ? error.message : null,
          actionLabel: canRetry ? 'Try again' : null,
          onAction: () => ref.invalidate(quizSessionProvider(quizId)),
        ),
      );
    }
    return session.attempt.isSubmitted
        ? QuizResultView(quizId: quizId, attempt: session.attempt)
        : QuizQuestionsView(quizId: quizId, session: session);
  }
}
