import 'package:bornocode_task/features/quiz/presentation/quiz_providers.dart';
import 'package:bornocode_task/shared/format.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class QuizCountdown extends ConsumerWidget {
  const QuizCountdown({required this.endsAt, super.key});

  final DateTime endsAt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(secondsProvider);
    final left = endsAt.difference(DateTime.now()).inSeconds;
    final seconds = left < 0 ? 0 : left;
    return Text(
      '${formatDuration(seconds)} left',
      style: TextStyle(
        color: seconds <= 60 ? Theme.of(context).colorScheme.error : null,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}
