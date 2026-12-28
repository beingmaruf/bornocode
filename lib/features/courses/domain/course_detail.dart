import 'package:bornocode_task/core/database/app_database.dart';

class CourseDetail {
  const CourseDetail({
    required this.course,
    required this.isEnrolled,
    required this.isBookmarked,
  });

  final Course course;
  final bool isEnrolled;
  final bool isBookmarked;
}
