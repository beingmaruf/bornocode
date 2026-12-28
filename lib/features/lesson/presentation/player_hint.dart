import 'package:flutter/widgets.dart';

/// A short answer to a gesture, such as "+10 seconds" or the new volume.
class PlayerHint {
  const PlayerHint({
    required this.icon,
    required this.alignment,
    this.text,
    this.level,
  });

  final IconData icon;
  final Alignment alignment;
  final String? text;

  /// From 0 to 1. Null when there is nothing to measure.
  final double? level;
}
