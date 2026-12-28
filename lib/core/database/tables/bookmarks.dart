import 'package:drift/drift.dart';

class Bookmarks extends Table {
  TextColumn get courseId => text()();
  TextColumn get serverId => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {courseId};
}
