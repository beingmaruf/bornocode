import 'package:drift/drift.dart';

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
