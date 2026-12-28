import 'package:drift/drift.dart';

/// Changes made on this device that the server has not confirmed yet.
class PendingMutations extends Table {
  IntColumn get seq => integer().autoIncrement()();
  TextColumn get mutationId => text().unique()();
  TextColumn get type => text()();

  /// The record it changes, such as `progress:<lessonId>`.
  TextColumn get entityKey => text()();
  TextColumn get payload => text()();
  IntColumn get baseRev => integer().nullable()();

  /// Once sent, the server may have applied it, so it is never edited again.
  BoolColumn get sent => boolean().withDefault(const Constant(false))();
}
