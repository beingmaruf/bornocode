import 'package:bornocode_task/features/courses/domain/my_course.dart';
import 'package:bornocode_task/features/courses/presentation/course_thumbnail.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class MyCourseTile extends StatelessWidget {
  const MyCourseTile({required this.item, super.key});

  final MyCourse item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: () => context.push('/course/${item.course.id}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            CourseThumbnail(url: item.course.thumbnailUrl),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.course.title,
                    style: theme.textTheme.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: item.fraction,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.isFinished
                        ? 'Finished'
                        : '${item.completedLessons} of '
                              '${item.totalLessons} lessons done',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
