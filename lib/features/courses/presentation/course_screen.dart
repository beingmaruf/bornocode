import 'package:bornocode_task/core/sync/sync_store.dart';
import 'package:bornocode_task/features/courses/data/course_repository.dart';
import 'package:bornocode_task/features/courses/presentation/course_main_action.dart';
import 'package:bornocode_task/features/courses/presentation/lesson_tile.dart';
import 'package:bornocode_task/features/quiz/presentation/course_quizzes.dart';
import 'package:bornocode_task/shared/message_view.dart';
import 'package:bornocode_task/shared/sync_banner.dart';
import 'package:bornocode_task/features/downloads/presentation/download_all_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
              padding: const EdgeInsets.only(top: 8, bottom: 24),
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
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Lessons',
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                          if (detail.isEnrolled)
                            DownloadAllButton(lessons: lessons),
                        ],
                      ),
                    ],
                  ),
                ),
                for (final item in lessons)
                  LessonTile(item: item, isEnrolled: detail.isEnrolled),
                if (detail.isEnrolled) CourseQuizzes(courseId: id),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: CourseMainAction(detail: detail, lessons: lessons),
        ),
      ),
    );
  }
}
