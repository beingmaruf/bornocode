import 'package:bornocode_task/features/lesson/presentation/lesson_playback.dart';
import 'package:bornocode_task/features/lesson/presentation/player_hint.dart';
import 'package:bornocode_task/features/lesson/presentation/player_hint_notifier.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Taps beside the buttons. One tap shows or hides the buttons. A double tap
/// goes back on the left, forward on the right, and pauses in the middle.
class PlayerTapArea extends ConsumerWidget {
  const PlayerTapArea({required this.playback, required this.onTap, super.key});

  final LessonPlayback playback;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hints = ref.read(playerHintProvider.notifier);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _part(() {
          playback.skip(-10);
          hints.show(
            const PlayerHint(
              icon: Icons.fast_rewind,
              alignment: Alignment(-0.8, 0),
              text: '-10 s',
            ),
          );
        }),
        _part(() {
          hints.show(
            PlayerHint(
              icon: playback.isActive ? Icons.pause : Icons.play_arrow,
              alignment: Alignment.center,
            ),
          );
          playback.toggle();
        }),
        _part(() {
          playback.skip(10);
          hints.show(
            const PlayerHint(
              icon: Icons.fast_forward,
              alignment: Alignment(0.8, 0),
              text: '+10 s',
            ),
          );
        }),
      ],
    );
  }

  Widget _part(VoidCallback onDoubleTap) => Expanded(
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: onTap,
      onDoubleTap: onDoubleTap,
    ),
  );
}
