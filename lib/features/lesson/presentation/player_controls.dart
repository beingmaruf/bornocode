import 'package:bornocode_task/features/lesson/presentation/lesson_playback.dart';
import 'package:bornocode_task/features/lesson/presentation/seek_bar_thumb.dart';
import 'package:bornocode_task/shared/format.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class PlayerControls extends StatelessWidget {
  const PlayerControls({
    required this.playback,
    required this.player,
    required this.showFullscreen,
    required this.isFullscreen,
    required this.onToggleFullscreen,
    super.key,
  });

  final LessonPlayback playback;
  final VideoPlayerController player;
  final bool showFullscreen;
  final bool isFullscreen;
  final VoidCallback onToggleFullscreen;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final value = player.value;
    final end = value.duration.inSeconds;
    final position = playback.shownSeconds.clamp(0, end);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Text(formatDuration(position)),
              Expanded(
                child: SliderTheme(
                  data: SliderThemeData(
                    thumbShape: const SeekBarThumb(),
                    thumbColor: colors.primary,
                    overlayShape: SliderComponentShape.noOverlay,
                    // The lighter part has already arrived on the phone.
                    secondaryActiveTrackColor: colors.onSurface.withValues(
                      alpha: 0.5,
                    ),
                  ),
                  child: Slider(
                    value: position.toDouble(),
                    max: end == 0 ? 1 : end.toDouble(),
                    secondaryTrackValue: playback.loadedSeconds
                        .clamp(position, end)
                        .toDouble(),
                    semanticFormatterCallback: (v) => formatDuration(v.round()),
                    onChanged: (v) => playback.dragTo(v.round()),
                    onChangeEnd: (v) => playback.seek(v.round()),
                  ),
                ),
              ),
              Text(formatDuration(end)),
            ],
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            PopupMenuButton<double>(
              tooltip: 'Playback speed',
              initialValue: value.playbackSpeed,
              onSelected: player.setPlaybackSpeed,
              itemBuilder: (_) => [
                for (final s in const [0.75, 1.0, 1.25, 1.5, 2.0])
                  PopupMenuItem(value: s, child: Text('${s}x')),
              ],
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text('${value.playbackSpeed}x'),
              ),
            ),
            IconButton(
              tooltip: 'Back 10 seconds',
              icon: const Icon(Icons.replay_10),
              onPressed: () => playback.seek(position - 10),
            ),
            IconButton.filled(
              tooltip: playback.isActive ? 'Pause' : 'Play',
              iconSize: 32,
              icon: Icon(
                value.isCompleted
                    ? Icons.replay
                    : playback.isActive
                    ? Icons.pause
                    : Icons.play_arrow,
              ),
              onPressed: playback.toggle,
            ),
            IconButton(
              tooltip: 'Forward 10 seconds',
              icon: const Icon(Icons.forward_10),
              onPressed: () => playback.seek(position + 10),
            ),
            if (showFullscreen)
              IconButton(
                tooltip: isFullscreen ? 'Exit full screen' : 'Full screen',
                icon: Icon(
                  isFullscreen ? Icons.fullscreen_exit : Icons.fullscreen,
                ),
                onPressed: onToggleFullscreen,
              )
            else
              const SizedBox(width: 48),
          ],
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}
