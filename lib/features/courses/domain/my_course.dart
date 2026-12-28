import 'package:bornocode_task/core/database/app_database.dart';

/// A course the student is enrolled in, with progress from this phone.
class MyCourse {
  const MyCourse({
    required this.course,
    required this.totalLessons,
    required this.completedLessons,
  });

  final Course course;
  final int totalLessons;
  final int completedLessons;

  double get fraction =>
      totalLessons == 0 ? 0 : completedLessons / totalLessons;
  bool get isFinished => totalLessons > 0 && completedLessons >= totalLessons;
}
