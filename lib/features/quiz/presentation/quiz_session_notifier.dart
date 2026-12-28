import 'dart:async';

import 'package:bornocode_task/core/network/api_exception.dart';
import 'package:bornocode_task/features/quiz/data/quiz_draft_store.dart';
import 'package:bornocode_task/features/quiz/data/quiz_repository.dart';
import 'package:bornocode_task/features/quiz/domain/answer_save_state.dart';
import 'package:bornocode_task/features/quiz/domain/quiz_attempt.dart';
import 'package:bornocode_task/features/quiz/domain/quiz_session.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Runs one quiz attempt. Each answer is kept on the phone at once and uploaded
/// shortly after; without a connection it keeps trying.
class QuizSessionNotifier extends AsyncNotifier<QuizSession> {
  QuizSessionNotifier(this.quizId);

  static const _saveDelay = Duration(milliseconds: 600);
  static const _retryDelay = Duration(seconds: 5);

  final String quizId;

  late QuizRepository _repository;
  late QuizDraftStore _drafts;
  Timer? _saveTimer;
  Timer? _endTimer;
  Future<void>? _saving;

  @override
  Future<QuizSession> build() async {
    _repository = ref.watch(quizRepositoryProvider);
    _drafts = ref.watch(quizDraftStoreProvider);
    ref.onDispose(() {
      _saveTimer?.cancel();
      _endTimer?.cancel();
    });
    final attempt = await _repository.start(quizId);
    // Present only when the last upload did not succeed, so it is newer.
    final draft = await _drafts.read(attempt.id);
    if (!ref.mounted) return QuizSession(attempt: attempt, answers: const {});
    if (draft != null) _scheduleSave(Duration.zero);
    final endsAt = attempt.endsAt;
    if (endsAt != null) {
      _endTimer = Timer(endsAt.difference(DateTime.now()), submit);
    }
    return QuizSession(
      attempt: attempt,
      answers: draft ?? attempt.answers,
      saveState: draft == null
          ? AnswerSaveState.saved
          : AnswerSaveState.onPhoneOnly,
    );
  }

  Future<void> choose(String questionId, int option) async {
    final session = state.value;
    if (session == null ||
        session.isSubmitting ||
        session.attempt.isSubmitted) {
      return;
    }
    final question = session.attempt.questions.firstWhere(
      (q) => q.id == questionId,
    );
    final old = session.answers[questionId] ?? const <int>{};
    final chosen = !question.isMultiple
        ? {option}
        : old.contains(option)
        ? old.difference({option})
        : {...old, option};
    final answers = {...session.answers, questionId: chosen};
    state = AsyncData(
      session.copyWith(answers: answers, saveState: AnswerSaveState.saving),
    );
    await _drafts.write(session.attempt.id, answers);
    if (ref.mounted) _scheduleSave(_saveDelay);
  }

  void _scheduleSave(Duration delay) {
    _saveTimer?.cancel();
    _saveTimer = Timer(delay, () {
      // One upload at a time, so an older one can never arrive last.
      _saving = (_saving ?? Future.value()).then((_) => _save());
    });
  }

  Future<void> _save() async {
    final session = ref.mounted ? state.value : null;
    if (session == null ||
        session.isSubmitting ||
        session.attempt.isSubmitted) {
      return;
    }
    final answers = session.answers;
    try {
      await _repository.saveAnswers(session.attempt.id, answers);
      if (!ref.mounted || !identical(state.value?.answers, answers)) return;
      await _drafts.delete(session.attempt.id);
      if (!ref.mounted || !identical(state.value?.answers, answers)) return;
      state = AsyncData(
        state.value!.copyWith(saveState: AnswerSaveState.saved),
      );
    } on ApiException catch (e) {
      if (!ref.mounted) return;
      if (e.code == 'ATTEMPT_CLOSED') return _showResult(session.attempt.id);
      state = AsyncData(
        state.value!.copyWith(saveState: AnswerSaveState.onPhoneOnly),
      );
      if (e.isRetryable) _scheduleSave(e.retryAfter ?? _retryDelay);
    }
  }

  /// Also called when the time is up. Safe to repeat.
  Future<void> submit() async {
    final session = ref.mounted ? state.value : null;
    if (session == null ||
        session.isSubmitting ||
        session.attempt.isSubmitted) {
      return;
    }
    _saveTimer?.cancel();
    state = AsyncData(
      session.copyWith(isSubmitting: true, submitError: () => null),
    );
    await _saving;
    try {
      _finish(await _repository.submit(session.attempt.id, session.answers));
    } on ApiException catch (e) {
      if (e.code == 'ATTEMPT_CLOSED') return _showResult(session.attempt.id);
      _submitFailed(e);
    }
  }

  /// The server closed the attempt itself, for example because time ran out.
  Future<void> _showResult(String attemptId) async {
    try {
      _finish(await _repository.attempt(attemptId));
    } on ApiException catch (e) {
      _submitFailed(e);
    }
  }

  void _submitFailed(ApiException e) {
    if (!ref.mounted) return;
    state = AsyncData(
      state.value!.copyWith(isSubmitting: false, submitError: () => e.message),
    );
  }

  void _finish(QuizAttempt attempt) {
    unawaited(_drafts.delete(attempt.id));
    if (!ref.mounted) return;
    _saveTimer?.cancel();
    _endTimer?.cancel();
    state = AsyncData(QuizSession(attempt: attempt, answers: attempt.answers));
  }
}

final quizSessionProvider = AsyncNotifierProvider.autoDispose
    .family<QuizSessionNotifier, QuizSession, String>(
      QuizSessionNotifier.new,
      // Starting an attempt is the student's choice, never automatic.
      retry: (_, _) => null,
    );
