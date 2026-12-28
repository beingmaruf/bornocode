import 'package:bornocode_task/core/network/api_exception.dart';
import 'package:bornocode_task/features/quiz/presentation/quiz_providers.dart';
import 'package:bornocode_task/shared/format.dart';
import 'package:bornocode_task/shared/message_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// What to expect, before the clock starts.
class QuizScreen extends ConsumerWidget {
  const QuizScreen({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(quizProvider(id));
    final quiz = state.value;
    if (quiz == null) {
      final error = state.error;
      return Scaffold(
        appBar: AppBar(),
        body: error == null
            ? const Center(child: CircularProgressIndicator())
            : MessageView(
                icon: Icons.cloud_off_outlined,
                title: 'Could not open the quiz',
                body: error is ApiException ? error.message : null,
                actionLabel: 'Try again',
                onAction: () => ref.invalidate(quizProvider(id)),
              ),
      );
    }
    final limit = quiz.timeLimitSeconds;
    final max = quiz.maxAttempts;
    return Scaffold(
      appBar: AppBar(title: Text(quiz.title)),
      body: ListView(
        children: [
          if (quiz.description.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Text(quiz.description),
            ),
          ListTile(
            leading: const Icon(Icons.help_outline),
            title: Text('${quiz.questionCount} questions'),
          ),
          ListTile(
            leading: const Icon(Icons.timer_outlined),
            title: Text(
              limit == null
                  ? 'No time limit'
                  : '${formatDuration(limit)} to finish',
            ),
            subtitle: limit == null
                ? null
                : const Text('The time keeps running if you leave'),
          ),
          ListTile(
            leading: const Icon(Icons.flag_outlined),
            title: Text('${quiz.passPercent}% to pass'),
            subtitle: quiz.bestPercent == null
                ? null
                : Text('Your best: ${quiz.bestPercent}%'),
          ),
          ListTile(
            leading: const Icon(Icons.replay),
            title: Text(
              max == null
                  ? 'Try as often as you like'
                  : '${quiz.attemptsUsed} of $max attempts used',
            ),
          ),
          const ListTile(
            leading: Icon(Icons.cloud_done_outlined),
            title: Text('Your answers are saved as you go'),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: () => context.push('/quiz/$id/attempt'),
            child: const Text('Start quiz'),
          ),
        ),
      ),
    );
  }
}
