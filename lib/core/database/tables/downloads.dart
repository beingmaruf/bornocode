import 'package:bornocode_task/features/downloads/domain/download_state.dart';
import 'package:drift/drift.dart';

/// Lessons kept on this phone for watching offline. Never synced.
class Downloads extends Table {
  TextColumn get lessonId => text()();
  TextColumn get state => textEnum<DownloadState>()();
  IntColumn get receivedBytes => integer().withDefault(const Constant(0))();
  IntColumn get totalBytes => integer().nullable()();

  /// Set when the download is complete.
  TextColumn get fileName => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {lessonId};
}
