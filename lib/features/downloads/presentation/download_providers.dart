import 'package:bornocode_task/core/database/app_database.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Every download on this phone, by lesson id.
final downloadsProvider = StreamProvider<Map<String, Download>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return db
      .select(db.downloads)
      .watch()
      .map((rows) => {for (final row in rows) row.lessonId: row});
});
