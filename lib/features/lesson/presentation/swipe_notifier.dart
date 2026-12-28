import 'package:bornocode_task/features/lesson/presentation/swipe_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Pulling the video up opens full screen, pulling it down leaves it.
class SwipeNotifier extends Notifier<SwipeState> {
  static const _enoughDistance = SwipeState.limit / 2;
  static const _enoughSpeed = 300;

  @override
  SwipeState build() => const SwipeState();

  void drag(double delta, {required bool isFullscreen}) {
    final offset = state.offset + delta;
    state = SwipeState(
      offset: isFullscreen
          ? offset.clamp(0, SwipeState.limit)
          : offset.clamp(-SwipeState.limit, 0),
      isDragging: true,
    );
  }

  /// Puts the video back. Returns whether the pull was long or fast enough to
  /// switch full screen. A finger that turns back changes its mind.
  bool release(double speed, {required bool isFullscreen}) {
    final direction = isFullscreen ? 1 : -1;
    final distance = state.offset * direction;
    final forward = speed * direction;
    state = const SwipeState();
    return distance > 0 &&
        forward > -_enoughSpeed &&
        (forward > _enoughSpeed || distance > _enoughDistance);
  }
}

final swipeProvider = NotifierProvider.autoDispose<SwipeNotifier, SwipeState>(
  SwipeNotifier.new,
);
