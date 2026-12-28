import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../shared/format.dart';
import 'lesson_playback.dart';

/// Picture (or audio artwork) with its controls.
class PlayerView extends StatelessWidget {
  const PlayerView({
    required this.playback,
    required this.isAudio,
    required this.isFullscreen,
    required this.onToggleFullscreen,
    super.key,
  });

  final LessonPlayback playback;
  final bool isAudio;
  final bool isFullscreen;
  final VoidCallback onToggleFullscreen;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: playback,
      builder: (context, _) {
        final player = playback.player;
        final picture = ColoredBox(
          color: Colors.black,
          child: Center(child: _picture(context, player)),
        );
        final controls = player == null || playback.error != null
            ? const SizedBox.shrink()
            : _Controls(
                playback: playback,
                player: player,
                showFullscreen: !isAudio,
                isFullscreen: isFullscreen,
                onToggleFullscreen: onToggleFullscreen,
              );
        return Column(
          mainAxisSize: isFullscreen ? MainAxisSize.max : MainAxisSize.min,
          children: [
            if (isFullscreen)
              Expanded(child: picture)
            else
              AspectRatio(aspectRatio: isAudio ? 2.4 : 16 / 9, child: picture),
            controls,
          ],
        );
      },
    );
  }

  Widget _picture(BuildContext context, VideoPlayerController? player) {
    if (playback.error != null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              playback.error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => playback.load(autoplay: true),
              child: const Text('Try again'),
            ),
          ],
        ),
      );
    }
    if (player == null) return const CircularProgressIndicator();
    return Stack(
      alignment: Alignment.center,
      children: [
        if (isAudio)
          const Icon(Icons.headphones, size: 64, color: Colors.white70)
        else
          GestureDetector(
            onTap: playback.toggle,
            child: AspectRatio(
              aspectRatio: player.value.aspectRatio,
              child: VideoPlayer(player),
            ),
          ),
        if (player.value.isBuffering && !player.value.isCompleted)
          const CircularProgressIndicator(),
      ],
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.playback,
    required this.player,
    required this.showFullscreen,
    required this.isFullscreen,
    required this.onToggleFullscreen,
  });

  final LessonPlayback playback;
  final VideoPlayerController player;
  final bool showFullscreen;
  final bool isFullscreen;
  final VoidCallback onToggleFullscreen;

  @override
  Widget build(BuildContext context) {
    final value = player.value;
    final end = value.duration.inSeconds;
    final position = playback.positionSeconds.clamp(0, end);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Text(formatDuration(position)),
              Expanded(
                child: Slider(
                  value: position.toDouble(),
                  max: end == 0 ? 1 : end.toDouble(),
                  semanticFormatterCallback: (v) => formatDuration(v.round()),
                  onChanged: (v) => playback.seek(v.round()),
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
              tooltip: value.isPlaying ? 'Pause' : 'Play',
              iconSize: 32,
              icon: Icon(
                value.isCompleted
                    ? Icons.replay
                    : value.isPlaying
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
