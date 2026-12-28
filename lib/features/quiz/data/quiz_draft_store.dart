import 'dart:convert';

import 'package:bornocode_task/core/database/app_database.dart';
import 'package:bornocode_task/features/quiz/domain/quiz_answers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Keeps answers on the phone until the server has them.
class QuizDraftStore {
  QuizDraftStore(this._db);

  final AppDatabase _db;

  Future<QuizAnswers?> read(String attemptId) async {
    final row = await (_db.select(
      _db.quizDrafts,
    )..where((t) => t.attemptId.equals(attemptId))).getSingleOrNull();
    return row == null
        ? null
        : quizAnswersFromJson(jsonDecode(row.answers) as List);
  }

  Future<void> write(String attemptId, QuizAnswers answers) => _db
      .into(_db.quizDrafts)
      .insertOnConflictUpdate(
        QuizDraftsCompanion.insert(
          attemptId: attemptId,
          answers: jsonEncode(quizAnswersToJson(answers)),
        ),
      );

  Future<void> delete(String attemptId) => (_db.delete(
    _db.quizDrafts,
  )..where((t) => t.attemptId.equals(attemptId))).go();
}

final quizDraftStoreProvider = Provider<QuizDraftStore>(
  (ref) => QuizDraftStore(ref.watch(appDatabaseProvider)),
);
