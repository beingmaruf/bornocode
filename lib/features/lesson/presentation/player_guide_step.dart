import 'package:flutter/material.dart';

/// One gesture and what it does.
class PlayerGuideStep extends StatelessWidget {
  const PlayerGuideStep({
    required this.icon,
    required this.gesture,
    required this.result,
    super.key,
  });

  final IconData icon;
  final String gesture;
  final String result;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    // Shrinks instead of overflowing when the student uses large letters.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [
            Icon(icon, size: 36, color: Colors.white),
            Text(gesture, style: styles.bodySmall),
            Text(result, style: styles.titleSmall),
          ],
        ),
      ),
    );
  }
}
