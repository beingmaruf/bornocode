import 'package:drift/drift.dart';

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
