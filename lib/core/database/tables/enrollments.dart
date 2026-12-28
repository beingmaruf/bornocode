import 'package:drift/drift.dart';

class Enrollments extends Table {
  TextColumn get courseId => text()();

  /// Server id; null until the server has confirmed the enrollment.
  TextColumn get serverId => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {courseId};
}
