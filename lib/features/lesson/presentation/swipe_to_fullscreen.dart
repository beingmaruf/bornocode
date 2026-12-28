import 'package:bornocode_task/features/lesson/presentation/swipe_notifier.dart';
import 'package:bornocode_task/features/lesson/presentation/swipe_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Lets the video rise and grow under the finger on the way to full screen,
/// and sink and shrink on the way back.
class SwipeToFullscreen extends ConsumerWidget {
  const SwipeToFullscreen({
    required this.isFullscreen,
    required this.onToggle,
    required this.child,
    super.key,
  });

  final bool isFullscreen;
  final VoidCallback onToggle;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final swipe = ref.watch(swipeProvider);
    final notifier = ref.read(swipeProvider.notifier);
    return GestureDetector(
      onVerticalDragUpdate: (details) =>
          notifier.drag(details.delta.dy, isFullscreen: isFullscreen),
      onVerticalDragEnd: (details) {
        final isMeant = notifier.release(
          details.primaryVelocity ?? 0,
          isFullscreen: isFullscreen,
        );
        if (isMeant) onToggle();
      },
      onVerticalDragCancel: () =>
          notifier.release(0, isFullscreen: isFullscreen),
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: swipe.offset),
        duration: swipe.duration,
        curve: Curves.easeOutCubic,
        builder: (context, offset, child) {
          final pulled = offset / SwipeState.limit;
          return Transform.translate(
            offset: Offset(0, offset * 0.6),
            child: Transform.scale(
              // Up is negative: 15% larger. Down: 25% smaller.
              scale: pulled < 0 ? 1 - pulled * 0.15 : 1 - pulled * 0.25,
              child: child,
            ),
          );
        },
        child: child,
      ),
    );
  }
}
