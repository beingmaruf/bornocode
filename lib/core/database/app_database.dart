import 'package:bornocode_task/core/database/tables/bookmarks.dart';
import 'package:bornocode_task/core/database/tables/courses.dart';
import 'package:bornocode_task/core/database/tables/enrollments.dart';
import 'package:bornocode_task/core/database/tables/lessons.dart';
import 'package:bornocode_task/core/database/tables/notes.dart';
import 'package:bornocode_task/core/database/tables/pending_mutations.dart';
import 'package:bornocode_task/core/database/tables/progress_entries.dart';
import 'package:bornocode_task/core/database/tables/sync_meta.dart';
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

part 'app_database.g.dart';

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
