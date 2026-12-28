import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';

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

class LessonItem {
  const LessonItem(this.lesson, this.progress);

  final Lesson lesson;
  final LessonProgress? progress;

  bool get isCompleted => progress?.completed ?? false;
}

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

/// Where the student should go next: the unfinished lesson they opened last,
/// otherwise the first unfinished one. Null when nothing is left.
LessonItem? nextLesson(List<LessonItem> lessons) {
  final open = lessons.where((l) => !l.isCompleted && !l.lesson.isLocked);
  final started = open.where((l) => l.progress != null).toList()
    ..sort((a, b) => b.progress!.updatedAt.compareTo(a.progress!.updatedAt));
  return started.firstOrNull ?? open.firstOrNull;
}

/// Reads courses from the local database, so every screen works offline.
class CourseRepository {
  CourseRepository(this._db);

  final AppDatabase _db;

  /// Most recently studied first.
  Stream<List<MyCourse>> watchMyCourses() => _db
      .customSelect(
        '''
        SELECT c.*,
               COUNT(l.id) AS total,
               COALESCE(SUM(p.completed), 0) AS done
        FROM enrollments e
        JOIN courses c ON c.id = e.course_id
        LEFT JOIN lessons l ON l.course_id = c.id
        LEFT JOIN progress_entries p ON p.lesson_id = l.id
        GROUP BY c.id
        ORDER BY COALESCE(MAX(p.updated_at), e.created_at) DESC, c.title
        ''',
        readsFrom: {
          _db.enrollments,
          _db.courses,
          _db.lessons,
          _db.progressEntries,
        },
      )
      .watch()
      .map(
        (rows) => [
          for (final row in rows)
            MyCourse(
              course: _db.courses.map(row.data),
              totalLessons: row.read<int>('total'),
              completedLessons: row.read<int>('done'),
            ),
        ],
      );

  Stream<List<Course>> watchCatalog({
    String search = '',
    String? category,
    bool savedOnly = false,
  }) {
    final c = _db.courses;
    final query = _db.select(c)
      ..where((t) => t.status.equals('published'))
      ..orderBy([(t) => OrderingTerm.asc(t.title)]);
    final words = search.trim().toLowerCase();
    if (words.isNotEmpty) {
      // instr, unlike LIKE, has no wildcard characters to escape.
      query.where(
        (t) => FunctionCallExpression<int>('instr', [
          (t.title + const Constant(' ') + t.instructorName).lower(),
          Variable(words),
        ]).isBiggerThanValue(0),
      );
    }
    if (category != null) query.where((t) => t.category.equals(category));
    if (savedOnly) {
      query.where(
        (t) => t.id.isInQuery(
          _db.selectOnly(_db.bookmarks)..addColumns([_db.bookmarks.courseId]),
        ),
      );
    }
    return query.watch();
  }

  Stream<List<String>> watchCategories() {
    final category = _db.courses.category;
    return (_db.selectOnly(_db.courses, distinct: true)
          ..addColumns([category])
          ..where(_db.courses.status.equals('published'))
          ..orderBy([OrderingTerm.asc(category)]))
        .map((row) => row.read(category)!)
        .watch();
  }

  Stream<CourseDetail?> watchCourse(String id) =>
      (_db.select(_db.courses).join([
        leftOuterJoin(
          _db.enrollments,
          _db.enrollments.courseId.equalsExp(_db.courses.id),
        ),
        leftOuterJoin(
          _db.bookmarks,
          _db.bookmarks.courseId.equalsExp(_db.courses.id),
        ),
      ])..where(_db.courses.id.equals(id))).watchSingleOrNull().map(
        (row) => row == null
            ? null
            : CourseDetail(
                course: row.readTable(_db.courses),
                isEnrolled: row.readTableOrNull(_db.enrollments) != null,
                isBookmarked: row.readTableOrNull(_db.bookmarks) != null,
              ),
      );

  Stream<List<LessonItem>> watchLessons(String courseId) =>
      _lessons(_db.lessons.courseId.equals(courseId)).watch();

  Stream<LessonItem?> watchLesson(String id) =>
      _lessons(_db.lessons.id.equals(id)).watchSingleOrNull();

  Selectable<LessonItem> _lessons(Expression<bool> filter) =>
      (_db.select(_db.lessons).join([
              leftOuterJoin(
                _db.progressEntries,
                _db.progressEntries.lessonId.equalsExp(_db.lessons.id),
              ),
            ])
            ..where(filter)
            ..orderBy([OrderingTerm.asc(_db.lessons.position)]))
          .map(
            (row) => LessonItem(
              row.readTable(_db.lessons),
              row.readTableOrNull(_db.progressEntries),
            ),
          );
}

final courseRepositoryProvider = Provider<CourseRepository>(
  (ref) => CourseRepository(ref.watch(appDatabaseProvider)),
);

final myCoursesProvider = StreamProvider.autoDispose<List<MyCourse>>(
  (ref) => ref.watch(courseRepositoryProvider).watchMyCourses(),
);

final categoriesProvider = StreamProvider.autoDispose<List<String>>(
  (ref) => ref.watch(courseRepositoryProvider).watchCategories(),
);

typedef CatalogFilter = ({String search, String? category, bool savedOnly});

final catalogProvider = StreamProvider.autoDispose
    .family<List<Course>, CatalogFilter>(
      (ref, f) => ref
          .watch(courseRepositoryProvider)
          .watchCatalog(
            search: f.search,
            category: f.category,
            savedOnly: f.savedOnly,
          ),
    );

final courseProvider = StreamProvider.autoDispose.family<CourseDetail?, String>(
  (ref, id) => ref.watch(courseRepositoryProvider).watchCourse(id),
);

final courseLessonsProvider = StreamProvider.autoDispose
    .family<List<LessonItem>, String>(
      (ref, id) => ref.watch(courseRepositoryProvider).watchLessons(id),
    );

final lessonProvider = StreamProvider.autoDispose.family<LessonItem?, String>(
  (ref, id) => ref.watch(courseRepositoryProvider).watchLesson(id),
);
