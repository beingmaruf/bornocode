import 'package:bornocode_task/features/lesson/presentation/player_guide_step.dart';
import 'package:flutter/material.dart';

/// Explains the gestures, on the places where they work. Closes by itself, and
/// the line at the bottom shows when.
class PlayerGuide extends StatelessWidget {
  const PlayerGuide({
    required this.isFullscreen,
    required this.onClose,
    super.key,
  });

  static const length = Duration(seconds: 6);

  final bool isFullscreen;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final steps = isFullscreen
        ? const [
            PlayerGuideStep(
              icon: Icons.brightness_6,
              gesture: 'Slide up or down',
              result: 'Brightness',
            ),
            PlayerGuideStep(
              icon: Icons.swipe_down,
              gesture: 'Slide down',
              result: 'Leave full screen',
            ),
            PlayerGuideStep(
              icon: Icons.volume_up,
              gesture: 'Slide up or down',
              result: 'Volume',
            ),
          ]
        : const [
            PlayerGuideStep(
              icon: Icons.replay_10,
              gesture: 'Double tap',
              result: 'Go back',
            ),
            PlayerGuideStep(
              icon: Icons.play_arrow,
              gesture: 'Double tap',
              result: 'Play or pause',
            ),
            PlayerGuideStep(
              icon: Icons.forward_10,
              gesture: 'Double tap',
              result: 'Go forward',
            ),
          ];
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onClose,
      child: ColoredBox(
        color: Colors.black87,
        child: Column(
          children: [
            Expanded(
              child: Row(
                children: [for (final step in steps) Expanded(child: step)],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 8, 4),
              child: Row(
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        isFullscreen
                            ? 'Double taps work here too.'
                            : 'Slide up for full screen.',
                      ),
                    ),
                  ),
                  TextButton(onPressed: onClose, child: const Text('Got it')),
                ],
              ),
            ),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: length,
              onEnd: onClose,
              builder: (_, passed, _) => LinearProgressIndicator(
                value: passed,
                minHeight: 3,
                color: Colors.white,
                backgroundColor: Colors.white24,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
