import 'package:bornocode_task/features/lesson/domain/device_level.dart';
import 'package:bornocode_task/features/lesson/presentation/level_control.dart';
import 'package:bornocode_task/features/lesson/presentation/swipe_notifier.dart';
import 'package:bornocode_task/features/lesson/presentation/swipe_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Lets the video grow in every direction under the finger on the way to full
/// screen, and shrink and sink on the way back. In full screen the left side
/// changes the brightness and the right side the volume, so only a slide in the
/// middle leaves it.
class SwipeToFullscreen extends ConsumerWidget {
  const SwipeToFullscreen({
    required this.isFullscreen,
    required this.onToggle,
    required this.onVolumeTouched,
    required this.child,
    super.key,
  });

  final bool isFullscreen;
  final VoidCallback onToggle;

  /// A student who slides for sound does not want the video to stay muted.
  final VoidCallback onVolumeTouched;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final swipe = ref.watch(swipeProvider);
    final notifier = ref.read(swipeProvider.notifier);
    final levels = ref.watch(levelControlProvider);
    return GestureDetector(
      onVerticalDragStart: (details) {
        levels.end();
        if (!isFullscreen) return;
        final place = details.localPosition.dx / context.size!.width;
        if (place < 1 / 3) {
          levels.start(DeviceLevel.brightness);
        } else if (place > 2 / 3) {
          levels.start(DeviceLevel.volume);
          onVolumeTouched();
        }
      },
      onVerticalDragUpdate: (details) {
        if (levels.isActive) {
          levels.slide(-details.delta.dy / (context.size!.height * 0.8));
        } else {
          notifier.drag(details.delta.dy, isFullscreen: isFullscreen);
        }
      },
      onVerticalDragEnd: (details) {
        if (levels.isActive) return levels.end();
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
            offset: Offset(0, pulled < 0 ? 0 : offset * 0.4),
            child: Transform.scale(
              // Up is negative, so the video gets up to 30% larger.
              scale: 1 - pulled * 0.3,
              child: child,
            ),
          );
        },
        child: child,
      ),
    );
  }
}
