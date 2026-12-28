import 'package:bornocode_task/features/lesson/presentation/swipe_notifier.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Goes dark while the video is pulled up, so that only the video is left.
class SwipeDimmed extends ConsumerWidget {
  const SwipeDimmed({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final swipe = ref.watch(swipeProvider);
    return AnimatedContainer(
      duration: swipe.duration,
      foregroundDecoration: BoxDecoration(
        color: Colors.black.withValues(alpha: swipe.progress),
      ),
      child: child,
    );
  }
}
