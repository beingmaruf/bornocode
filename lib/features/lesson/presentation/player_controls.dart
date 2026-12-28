import 'package:bornocode_task/features/lesson/presentation/delayed_fade.dart';
import 'package:bornocode_task/features/lesson/presentation/lesson_playback.dart';
import 'package:bornocode_task/features/lesson/presentation/seek_bar.dart';
import 'package:bornocode_task/shared/format.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

/// The buttons on top of the picture. Touches beside them go through.
class PlayerControls extends StatelessWidget {
  const PlayerControls({
    required this.playback,
    required this.player,
    required this.showFullscreen,
    required this.isFullscreen,
    required this.onToggleFullscreen,
    required this.onTouched,
    super.key,
  });

  final LessonPlayback playback;
  final VideoPlayerController player;
  final bool showFullscreen;
  final bool isFullscreen;
  final VoidCallback onToggleFullscreen;

  /// The student used a button, so the controls should stay a while longer.
  final VoidCallback onTouched;

  @override
  Widget build(BuildContext context) {
    final value = player.value;
    final end = value.duration.inSeconds;
    final position = playback.shownSeconds.clamp(0, end);
    return Stack(
      children: [
        const BackButton(),
        Align(
          alignment: Alignment.topRight,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: playback.isMuted ? 'Sound on' : 'Mute',
                icon: Icon(
                  playback.isMuted ? Icons.volume_off : Icons.volume_up,
                ),
                onPressed: () {
                  playback.setMuted(!playback.isMuted);
                  onTouched();
                },
              ),
              PopupMenuButton<double>(
                tooltip: 'Playback speed',
                initialValue: value.playbackSpeed,
                onSelected: (speed) {
                  player.setPlaybackSpeed(speed);
                  onTouched();
                },
                itemBuilder: (_) => [
                  for (final s in const [0.75, 1.0, 1.25, 1.5, 2.0])
                    PopupMenuItem(value: s, child: Text('${s}x')),
                ],
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('${value.playbackSpeed}x'),
                ),
              ),
            ],
          ),
        ),
        Center(
          child: DelayedFade(
            isVisible: !playback.isLoading,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 24,
              children: [
                IconButton(
                  tooltip: 'Back 10 seconds',
                  iconSize: 32,
                  icon: const Icon(Icons.replay_10),
                  onPressed: () => _seek(position - 10),
                ),
                IconButton(
                  tooltip: playback.isActive ? 'Pause' : 'Play',
                  iconSize: 48,
                  icon: Icon(
                    value.isCompleted
                        ? Icons.replay
                        : playback.isActive
                        ? Icons.pause
                        : Icons.play_arrow,
                  ),
                  onPressed: () {
                    playback.toggle();
                    onTouched();
                  },
                ),
                IconButton(
                  tooltip: 'Forward 10 seconds',
                  iconSize: 32,
                  icon: const Icon(Icons.forward_10),
                  onPressed: () => _seek(position + 10),
                ),
              ],
            ),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 16, right: 4),
                child: Row(
                  children: [
                    IgnorePointer(
                      child: Text(
                        '${formatDuration(position)} / ${formatDuration(end)}',
                      ),
                    ),
                    const Spacer(),
                    if (showFullscreen)
                      IconButton(
                        tooltip: isFullscreen
                            ? 'Exit full screen'
                            : 'Full screen',
                        icon: Icon(
                          isFullscreen
                              ? Icons.fullscreen_exit
                              : Icons.fullscreen,
                        ),
                        onPressed: () {
                          onToggleFullscreen();
                          onTouched();
                        },
                      )
                    else
                      const SizedBox(height: 48),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: SeekBar(
                  position: position,
                  loaded: playback.loadedSeconds,
                  end: end,
                  onDrag: (seconds) {
                    playback.dragTo(seconds);
                    onTouched();
                  },
                  onRelease: _seek,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _seek(int seconds) {
    playback.seek(seconds);
    onTouched();
  }
}
