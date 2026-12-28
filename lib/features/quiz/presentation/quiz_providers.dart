import 'package:bornocode_task/features/quiz/data/quiz_repository.dart';
import 'package:bornocode_task/features/quiz/domain/quiz.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final courseQuizzesProvider = FutureProvider.autoDispose
    .family<List<Quiz>, String>(
      (ref, courseId) => ref.watch(quizRepositoryProvider).forCourse(courseId),
    );

final quizProvider = FutureProvider.autoDispose.family<Quiz, String>(
  (ref, id) => ref.watch(quizRepositoryProvider).quiz(id),
);

/// Ticks every second while a countdown is on screen.
final secondsProvider = StreamProvider.autoDispose<DateTime>(
  (ref) => Stream.periodic(const Duration(seconds: 1), (_) => DateTime.now()),
);
