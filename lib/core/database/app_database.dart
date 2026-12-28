import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

part 'app_database.g.dart';

class Courses extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get description => text()();
  TextColumn get category => text()();
  TextColumn get level => text()();
  TextColumn get status => text()();
  TextColumn get thumbnailUrl => text().nullable()();
  TextColumn get instructorName => text()();
  IntColumn get lessonCount => integer()();
  IntColumn get price => integer()();
  RealColumn get ratingAverage => real().nullable()();
  IntColumn get ratingCount => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

@TableIndex(name: 'lessons_by_course', columns: {#courseId, #position})
class Lessons extends Table {
  TextColumn get id => text()();
  TextColumn get courseId => text()();
  TextColumn get title => text()();
  TextColumn get type => text()();
  TextColumn get content => text().nullable()();
  TextColumn get mediaId => text().nullable()();
  IntColumn get durationSeconds => integer().nullable()();
  IntColumn get position => integer()();
  BoolColumn get isPreview => boolean()();
  BoolColumn get isLocked => boolean()();

  @override
  Set<Column> get primaryKey => {id};
}

class Enrollments extends Table {
  TextColumn get courseId => text()();

  /// Server id; null until the server has confirmed the enrollment.
  TextColumn get serverId => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {courseId};
}

class Bookmarks extends Table {
  TextColumn get courseId => text()();
  TextColumn get serverId => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {courseId};
}

@DataClassName('LessonProgress')
class ProgressEntries extends Table {
  TextColumn get lessonId => text()();
  TextColumn get serverId => text().nullable()();
  IntColumn get positionSeconds => integer()();
  BoolColumn get completed => boolean()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {lessonId};
}

@TableIndex(name: 'notes_by_lesson', columns: {#lessonId})
class Notes extends Table {
  TextColumn get id => text()();
  TextColumn get lessonId => text()();
  TextColumn get body => text()();
  IntColumn get atSeconds => integer().nullable()();

  /// Last revision seen from the server; null until first uploaded.
  IntColumn get rev => integer().nullable()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Changes made on this device that the server has not confirmed yet.
class PendingMutations extends Table {
  IntColumn get seq => integer().autoIncrement()();
  TextColumn get mutationId => text().unique()();
  TextColumn get type => text()();

  /// The record it changes, such as `progress:<lessonId>`.
  TextColumn get entityKey => text()();
  TextColumn get payload => text()();
  IntColumn get baseRev => integer().nullable()();

  /// Once sent, the server may have applied it, so it is never edited again.
  BoolColumn get sent => boolean().withDefault(const Constant(false))();
}

/// One row: whose data this is and how far it has been synced.
class SyncMeta extends Table {
  IntColumn get id => integer().withDefault(const Constant(0))();
  TextColumn get ownerId => text()();
  TextColumn get cursor => text().nullable()();
  DateTimeColumn get lastSyncedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(
  tables: [
    Courses,
    Lessons,
    Enrollments,
    Bookmarks,
    ProgressEntries,
    Notes,
    PendingMutations,
    SyncMeta,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'learning'));

  @override
  int get schemaVersion => 1;

  Future<void> clearAll() => transaction(() async {
    for (final table in allTables) {
      await delete(table).go();
    }
  });
}

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});
