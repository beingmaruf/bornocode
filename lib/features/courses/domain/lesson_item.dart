import 'package:bornocode_task/core/database/app_database.dart';

class LessonItem {
  const LessonItem(this.lesson, this.progress);

  final Lesson lesson;
  final LessonProgress? progress;

  /// Reading lessons are always on the phone, as part of sync.
  bool get canDownload => !lesson.isLocked && lesson.mediaId != null;

  bool get isCompleted => progress?.completed ?? false;
}
