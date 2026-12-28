import 'package:drift/drift.dart';

/// Quiz answers the server has not confirmed yet, so that closing the app
/// without internet does not lose them. Removed once they are uploaded.
class QuizDrafts extends Table {
  TextColumn get attemptId => text()();
  TextColumn get answers => text()();

  @override
  Set<Column> get primaryKey => {attemptId};
}
