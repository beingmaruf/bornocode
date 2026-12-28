import 'package:bornocode_task/core/database/app_database.dart';

class LessonItem {
  const LessonItem(this.lesson, this.progress);

  final Lesson lesson;
  final LessonProgress? progress;

  bool get isCompleted => progress?.completed ?? false;
}
