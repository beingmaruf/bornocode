import 'package:bornocode_task/features/quiz/domain/quiz.dart';
import 'package:bornocode_task/shared/format.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class QuizTile extends StatelessWidget {
  const QuizTile({required this.quiz, super.key});

  final Quiz quiz;

  @override
  Widget build(BuildContext context) {
    final limit = quiz.timeLimitSeconds;
    return ListTile(
      leading: Icon(
        quiz.passed ? Icons.check_circle : Icons.quiz_outlined,
        color: quiz.passed ? Theme.of(context).colorScheme.primary : null,
        semanticLabel: quiz.passed ? 'Passed' : null,
      ),
      title: Text(quiz.title),
      subtitle: Text(
        [
          '${quiz.questionCount} questions',
          if (limit != null) formatDuration(limit),
          if (quiz.bestPercent != null) 'Best ${quiz.bestPercent}%',
        ].join('  ·  '),
      ),
      onTap: () => context.push('/quiz/${quiz.id}'),
    );
  }
}
