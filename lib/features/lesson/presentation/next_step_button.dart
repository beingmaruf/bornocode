import 'package:bornocode_task/core/sync/sync_store.dart';
import 'package:bornocode_task/features/courses/data/course_repository.dart';
import 'package:bornocode_task/features/courses/domain/lesson_item.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Marks a reading as done, then leads to the next lesson.
class NextStepButton extends ConsumerWidget {
  const NextStepButton({required this.item, super.key});

  final LessonItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lesson = item.lesson;
    final lessons =
        ref.watch(courseLessonsProvider(lesson.courseId)).value ?? const [];
    final following = lessons
        .where((l) => l.lesson.position > lesson.position && !l.lesson.isLocked)
        .firstOrNull;
    final Widget button;
    if (!item.isCompleted) {
      if (lesson.type != 'article') return const SizedBox.shrink();
      button = FilledButton(
        onPressed: () => ref
            .read(syncStoreProvider)
            .saveProgress(lesson.id, positionSeconds: 0, completed: true),
        child: const Text('Mark as done'),
      );
    } else if (following != null) {
      button = FilledButton(
        onPressed: () =>
            context.pushReplacement('/lesson/${following.lesson.id}'),
        child: Text(
          'Next: ${following.lesson.title}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      );
    } else {
      button = FilledButton.tonal(
        onPressed: () => context.pop(),
        child: const Text('Back to course'),
      );
    }
    return SafeArea(
      child: Padding(padding: const EdgeInsets.all(16), child: button),
    );
  }
}
