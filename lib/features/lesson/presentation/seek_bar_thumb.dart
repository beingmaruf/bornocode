import 'package:flutter/material.dart';

/// The circle on the seek bar. Hidden while watching; it grows when the
/// student touches the bar and shrinks away after.
class SeekBarThumb extends SliderComponentShape {
  const SeekBarThumb();

  static const _radius = 8.0;

  /// Taller than it looks, so that the thin bar is still easy to touch.
  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      const Size(_radius * 2, 32);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    if (activationAnimation.value == 0) return;
    context.canvas.drawCircle(
      center,
      _radius * activationAnimation.value,
      Paint()..color = sliderTheme.thumbColor!,
    );
  }
}
