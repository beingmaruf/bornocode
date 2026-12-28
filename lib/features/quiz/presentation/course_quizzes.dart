import 'package:bornocode_task/features/quiz/presentation/quiz_providers.dart';
import 'package:bornocode_task/features/quiz/presentation/quiz_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Quizzes of a course the student has joined. Hidden when there are none.
class CourseQuizzes extends ConsumerWidget {
  const CourseQuizzes({required this.courseId, super.key});

  final String courseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(courseQuizzesProvider(courseId));
    final quizzes = state.value;
    if (quizzes == null && !state.hasError ||
        quizzes != null && quizzes.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
          child: Text(
            'Quizzes',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        if (quizzes == null)
          ListTile(
            leading: const Icon(Icons.cloud_off_outlined),
            title: const Text('Quizzes need internet'),
            trailing: TextButton(
              onPressed: () => ref.invalidate(courseQuizzesProvider(courseId)),
              child: const Text('Try again'),
            ),
          )
        else
          for (final quiz in quizzes) QuizTile(quiz: quiz),
      ],
    );
  }
}
