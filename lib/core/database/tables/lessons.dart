import 'package:drift/drift.dart';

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
