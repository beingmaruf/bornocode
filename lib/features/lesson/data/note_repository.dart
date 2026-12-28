import 'package:bornocode_task/core/database/app_database.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final lessonNotesProvider = StreamProvider.autoDispose
    .family<List<Note>, String>((ref, lessonId) {
      final db = ref.watch(appDatabaseProvider);
      return (db.select(db.notes)
            ..where((t) => t.lessonId.equals(lessonId))
            ..orderBy([
              (t) => OrderingTerm.asc(t.atSeconds),
              (t) => OrderingTerm.asc(t.updatedAt),
            ]))
          .watch();
    });
