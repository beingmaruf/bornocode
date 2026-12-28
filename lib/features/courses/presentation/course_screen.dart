import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/sync/sync_store.dart';
import '../../../shared/message_view.dart';
import '../../../shared/sync_widgets.dart';
import '../data/course_repository.dart';
import 'course_widgets.dart';

class CourseScreen extends ConsumerWidget {
  const CourseScreen({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(courseProvider(id));
    final detail = state.value;
    final lessons = ref.watch(courseLessonsProvider(id)).value ?? const [];
    if (detail == null) {
      return Scaffold(
        appBar: AppBar(),
        body: state.isLoading
            ? const Center(child: CircularProgressIndicator())
            : const MessageView(
                icon: Icons.search_off,
                title: 'This course is no longer available',
              ),
      );
    }

    final theme = Theme.of(context);
    final course = detail.course;
    final done = lessons.where((l) => l.isCompleted).length;
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: detail.isBookmarked ? 'Remove from saved' : 'Save course',
            icon: Icon(
              detail.isBookmarked ? Icons.bookmark : Icons.bookmark_outline,
            ),
            onPressed: () => ref
                .read(syncStoreProvider)
                .setBookmark(id, saved: !detail.isBookmarked),
          ),
        ],
      ),
      body: Column(
        children: [
          const SyncBanner(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(course.title, style: theme.textTheme.headlineSmall),
                      const SizedBox(height: 4),
                      Text('${course.instructorName}  ·  ${course.level}'),
                      const SizedBox(height: 16),
                      Text(course.description),
                      if (detail.isEnrolled && lessons.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        LinearProgressIndicator(
                          value: done / lessons.length,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        const SizedBox(height: 6),
                        Text('$done of ${lessons.length} lessons done'),
                      ],
                      const SizedBox(height: 24),
                      Text('Lessons', style: theme.textTheme.titleMedium),
                    ],
                  ),
                ),
                for (final item in lessons)
                  _LessonTile(item: item, isEnrolled: detail.isEnrolled),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: _MainAction(detail: detail, lessons: lessons),
        ),
      ),
    );
  }
}

/// The one thing to do next in this course.
class _MainAction extends ConsumerWidget {
  const _MainAction({required this.detail, required this.lessons});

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
              onPressed: null,
              child: Text('Buy for ${priceLabel(course.price)}'),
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

class _LessonTile extends StatelessWidget {
  const _LessonTile({required this.item, required this.isEnrolled});

  final LessonItem item;
  final bool isEnrolled;

  @override
  Widget build(BuildContext context) {
    final lesson = item.lesson;
    final seconds = lesson.durationSeconds;
    final type = switch (lesson.type) {
      'video' => 'Video',
      'audio' => 'Audio',
      'article' => 'Reading',
      _ => lesson.type,
    };
    return ListTile(
      enabled: !lesson.isLocked,
      leading: Icon(
        lesson.isLocked
            ? Icons.lock_outline
            : item.isCompleted
            ? Icons.check_circle
            : switch (lesson.type) {
                'video' => Icons.play_circle_outline,
                'audio' => Icons.headphones_outlined,
                _ => Icons.article_outlined,
              },
        color: item.isCompleted ? Theme.of(context).colorScheme.primary : null,
        semanticLabel: lesson.isLocked
            ? 'Locked'
            : item.isCompleted
            ? 'Done'
            : null,
      ),
      title: Text(lesson.title),
      subtitle: Text(
        [
          type,
          if (seconds != null) formatDuration(seconds),
          if (lesson.isPreview && !isEnrolled) 'Free preview',
        ].join('  ·  '),
      ),
      onTap: () => context.push('/lesson/${lesson.id}'),
    );
  }
}

String formatDuration(int seconds) =>
    '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
