import 'package:bornocode_task/features/lesson/presentation/lesson_playback.dart';
import 'package:bornocode_task/features/lesson/presentation/player_controls.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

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
            : PlayerControls(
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
    if (player == null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          if (playback.isSlowToStart)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Text(
                'Your connection is slow. Still loading…',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white),
              ),
            ),
        ],
      );
    }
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
          // The dark circle keeps it visible on any picture.
          const DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.black54,
              shape: BoxShape.circle,
            ),
            child: Padding(
              padding: EdgeInsets.all(12),
              child: CircularProgressIndicator(color: Colors.white),
            ),
          ),
      ],
    );
  }
}
