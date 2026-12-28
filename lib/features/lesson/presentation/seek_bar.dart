import 'package:bornocode_task/features/lesson/presentation/seek_bar_thumb.dart';
import 'package:bornocode_task/shared/format.dart';
import 'package:flutter/material.dart';

/// Watched part, loaded part and the rest of the lesson. All in seconds.
class SeekBar extends StatelessWidget {
  const SeekBar({
    required this.position,
    required this.loaded,
    required this.end,
    required this.onDrag,
    required this.onRelease,
    super.key,
  });

  final int position;
  final int loaded;
  final int end;
  final ValueChanged<int> onDrag;
  final ValueChanged<int> onRelease;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SliderTheme(
      data: SliderThemeData(
        thumbShape: const SeekBarThumb(),
        thumbColor: colors.primary,
        overlayShape: SliderComponentShape.noOverlay,
        inactiveTrackColor: Colors.white24,
        secondaryActiveTrackColor: Colors.white60,
      ),
      child: Slider(
        value: position.toDouble(),
        max: end == 0 ? 1 : end.toDouble(),
        secondaryTrackValue: loaded.clamp(position, end).toDouble(),
        semanticFormatterCallback: (v) => formatDuration(v.round()),
        onChanged: (v) => onDrag(v.round()),
        onChangeEnd: (v) => onRelease(v.round()),
      ),
    );
  }
}
