import 'package:bornocode_task/core/sync/sync_store.dart';
import 'package:bornocode_task/features/courses/data/course_repository.dart';
import 'package:bornocode_task/features/courses/domain/course_detail.dart';
import 'package:bornocode_task/features/courses/domain/lesson_item.dart';
import 'package:bornocode_task/shared/format.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// The one thing to do next in this course.
class CourseMainAction extends ConsumerWidget {
  const CourseMainAction({
    required this.detail,
    required this.lessons,
    super.key,
  });

  final CourseDetail detail;
  final List<LessonItem> lessons;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final course = detail.course;
    if (!detail.isEnrolled) {
      return course.price == 0
          ? FilledButton(
              onPressed: () => ref.read(syncStoreProvider).enroll(course.id),
              child: const Text('Join for free'),
            )
          : FilledButton(
              onPressed: () => context.push('/course/${course.id}/checkout'),
              child: Text('Buy for ${formatPrice(course.price)}'),
            );
    }
    final next = nextLesson(lessons);
    if (next == null) {
      // Joined offline: the other lessons unlock with the next sync.
      final waiting = lessons.any((l) => l.lesson.isLocked);
      return FilledButton.tonal(
        onPressed: null,
        child: Text(
          waiting ? 'Lessons unlock when you are online' : 'Course finished',
        ),
      );
    }
    final started = lessons.any((l) => l.progress != null);
    return FilledButton(
      onPressed: () => context.push('/lesson/${next.lesson.id}'),
      child: Text(
        '${started ? 'Continue' : 'Start'}: ${next.lesson.title}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
