import 'package:bornocode_task/core/database/app_database.dart';
import 'package:bornocode_task/core/sync/sync_store.dart';
import 'package:bornocode_task/features/courses/data/course_repository.dart';
import 'package:bornocode_task/features/courses/domain/catalog_filter.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _course(String id, String title, String category) => {
  'entity': 'course',
  'id': id,
  'op': 'upsert',
  'record': {
    'id': id,
    'title': title,
    'category': category,
    'level': 'beginner',
    'status': 'published',
    'instructorName': 'Imran',
    'lessonCount': 2,
    'price': 0,
  },
};

Map<String, dynamic> _lesson(String id, String course, int position) => {
  'entity': 'lesson',
  'id': id,
  'op': 'upsert',
  'record': {
    'id': id,
    'courseId': course,
    'title': id,
    'type': 'video',
    'position': position,
    'isPreview': false,
    'isLocked': false,
  },
};

void main() {
  late AppDatabase db;
  late SyncStore store;
  late CourseRepository courses;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    store = SyncStore(db);
    courses = CourseRepository(db);
    await store.openFor('s');
    await store.applyPage([
      _course('a', 'Flutter 100%', 'Mobile'),
      _course('b', 'SQL Basics', 'Data'),
      for (final c in ['a', 'b'])
        for (final i in [1, 2]) _lesson('$c$i', c, i),
    ], 'c');
  });

  tearDown(() => db.close());

  test('my courses count progress and put the latest studied first', () async {
    await store.enroll('a');
    await store.enroll('b');
    await store.saveProgress('a1', positionSeconds: 5, now: DateTime(2030));
    await store.saveProgress(
      'b1',
      positionSeconds: 30,
      completed: true,
      now: DateTime(2031),
    );
    final mine = await courses.watchMyCourses().first;
    expect(mine.map((c) => c.course.id), ['b', 'a']);
    expect(mine.first.completedLessons, 1);
    expect(mine.first.fraction, 0.5);
    expect(mine.last.completedLessons, 0);
  });

  test('continue picks the last opened unfinished lesson', () async {
    Future<String?> next() async =>
        nextLesson(await courses.watchLessons('a').first)?.lesson.id;
    expect(await next(), 'a1');
    await store.saveProgress('a2', positionSeconds: 5);
    expect(await next(), 'a2');
    await store.saveProgress('a2', positionSeconds: 30, completed: true);
    expect(await next(), 'a1');
    await store.saveProgress('a1', positionSeconds: 30, completed: true);
    expect(await next(), isNull);
  });

  test('catalog searches, filters and treats % as plain text', () async {
    Future<List<String>> find({
      String search = '',
      String? category,
      bool saved = false,
    }) async =>
        (await courses
                .watchCatalog(
                  CatalogFilter(
                    search: search,
                    category: category,
                    savedOnly: saved,
                  ),
                )
                .first)
            .map((c) => c.id)
            .toList();
    expect(await find(search: 'sql'), ['b']);
    expect(await find(search: '%'), ['a']);
    expect(await find(category: 'Mobile'), ['a']);
    await store.setBookmark('b', saved: true);
    expect(await find(saved: true), ['b']);
  });
}
