import 'package:drift/drift.dart';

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
