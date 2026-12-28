import 'package:drift/drift.dart';

/// One row: whose data this is and how far it has been synced.
class SyncMeta extends Table {
  IntColumn get id => integer().withDefault(const Constant(0))();
  TextColumn get ownerId => text()();
  TextColumn get cursor => text().nullable()();
  DateTimeColumn get lastSyncedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
