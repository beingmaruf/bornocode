import 'package:bornocode_task/core/database/app_database.dart';
import 'package:bornocode_task/features/courses/presentation/course_thumbnail.dart';
import 'package:bornocode_task/shared/format.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class CatalogTile extends StatelessWidget {
  const CatalogTile({required this.course, super.key});

  final Course course;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rating = course.ratingAverage;
    return InkWell(
      onTap: () => context.push('/course/${course.id}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            CourseThumbnail(url: course.thumbnailUrl),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    course.title,
                    style: theme.textTheme.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    course.instructorName,
                    style: theme.textTheme.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    [
                      formatPrice(course.price),
                      '${course.lessonCount} lessons',
                      if (rating != null && course.ratingCount > 0)
                        '★ ${rating.toStringAsFixed(1)}',
                    ].join('  ·  '),
                    style: theme.textTheme.labelMedium,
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
