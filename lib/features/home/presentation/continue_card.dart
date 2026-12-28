import 'package:bornocode_task/features/courses/data/course_repository.dart';
import 'package:bornocode_task/features/courses/domain/my_course.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// One tap back to where the student stopped.
class ContinueCard extends ConsumerWidget {
  const ContinueCard({required this.item, super.key});

  final MyCourse item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final onCard = theme.colorScheme.onPrimaryContainer;
    final lessons =
        ref.watch(courseLessonsProvider(item.course.id)).value ?? const [];
    final next = nextLesson(lessons);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Continue learning',
              style: theme.textTheme.labelLarge?.copyWith(color: onCard),
            ),
            const SizedBox(height: 8),
            Text(
              next?.lesson.title ?? item.course.title,
              style: theme.textTheme.headlineSmall?.copyWith(color: onCard),
            ),
            if (next != null)
              Text(item.course.title, style: TextStyle(color: onCard)),
            const SizedBox(height: 16),
            LinearProgressIndicator(
              value: item.fraction,
              borderRadius: BorderRadius.circular(4),
              backgroundColor: theme.colorScheme.surface,
            ),
            const SizedBox(height: 6),
            Text(
              '${item.completedLessons} of ${item.totalLessons} lessons done',
              style: theme.textTheme.bodySmall?.copyWith(color: onCard),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              icon: const Icon(Icons.play_arrow),
              label: Text(next == null ? 'Open course' : 'Continue'),
              onPressed: () => context.push(
                next == null
                    ? '/course/${item.course.id}'
                    : '/lesson/${next.lesson.id}',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
