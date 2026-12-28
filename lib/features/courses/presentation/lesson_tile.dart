import 'package:bornocode_task/features/courses/domain/lesson_item.dart';
import 'package:bornocode_task/shared/format.dart';
import 'package:bornocode_task/features/downloads/presentation/download_button.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class LessonTile extends StatelessWidget {
  const LessonTile({required this.item, required this.isEnrolled, super.key});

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
      trailing: item.canDownload && isEnrolled
          ? DownloadButton(lessonId: lesson.id)
          : null,
      onTap: () => context.push('/lesson/${lesson.id}'),
    );
  }
}
