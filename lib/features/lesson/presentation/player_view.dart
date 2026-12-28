import 'package:bornocode_task/app/theme.dart';
import 'package:bornocode_task/features/lesson/presentation/delayed_fade.dart';
import 'package:bornocode_task/features/lesson/presentation/lesson_playback.dart';
import 'package:bornocode_task/features/lesson/presentation/player_controls.dart';
import 'package:bornocode_task/features/lesson/presentation/player_message.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

/// Picture (or audio artwork) with its controls on top.
class PlayerView extends StatelessWidget {
  const PlayerView({
    required this.playback,
    required this.isAudio,
    required this.isFullscreen,
    required this.showControls,
    required this.onToggleFullscreen,
    required this.tapArea,
    this.overlays = const [],
    required this.onControlTouched,
    super.key,
  });

  /// The player is dark in both themes, because it sits on a picture.
  static final _theme = buildTheme(Brightness.dark).copyWith(
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: Colors.white),
    ),
  );

  final LessonPlayback playback;
  final bool isAudio;
  final bool isFullscreen;
  final bool showControls;
  final VoidCallback onToggleFullscreen;

  /// Lies under the buttons and answers to every other touch.
  final Widget tapArea;

  /// Hints and explanations, above everything else.
  final List<Widget> overlays;
  final VoidCallback onControlTouched;

  @override
  Widget build(BuildContext context) {
    final view = Theme(
      data: _theme,
      child: Material(
        color: Colors.black,
        child: ListenableBuilder(
          listenable: playback,
          builder: (context, _) {
            final player = playback.player;
            return Stack(
              fit: StackFit.expand,
              children: [
                if (player == null || playback.error != null) ...[
                  PlayerMessage(playback: playback),
                  const Align(
                    alignment: Alignment.topLeft,
                    child: BackButton(),
                  ),
                ] else
                  _player(context, player),
                if (playback.error == null) ...overlays,
              ],
            );
          },
        ),
      ),
    );
    return isFullscreen ? view : AspectRatio(aspectRatio: 16 / 9, child: view);
  }

  Widget _player(BuildContext context, VideoPlayerController player) {
    final value = player.value;
    // Nothing is hidden behind the buttons of an audio lesson, and buttons
    // that disappear cannot be found with a screen reader.
    final isVisible =
        showControls ||
        isAudio ||
        value.isCompleted ||
        MediaQuery.accessibleNavigationOf(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        if (isAudio)
          const Align(
            alignment: Alignment(0, -0.85),
            child: Icon(Icons.headphones, size: 40, color: Colors.white70),
          )
        else
          Center(
            child: AspectRatio(
              aspectRatio: value.aspectRatio,
              child: VideoPlayer(player),
            ),
          ),
        IgnorePointer(
          child: AnimatedOpacity(
            opacity: isVisible ? 1 : 0,
            duration: const Duration(milliseconds: 200),
            child: const ColoredBox(color: Colors.black54),
          ),
        ),
        tapArea,
        IgnorePointer(
          ignoring: !isVisible,
          child: AnimatedOpacity(
            opacity: isVisible ? 1 : 0,
            duration: const Duration(milliseconds: 200),
            child: PlayerControls(
              playback: playback,
              player: player,
              showFullscreen: !isAudio,
              isFullscreen: isFullscreen,
              onToggleFullscreen: onToggleFullscreen,
              onTouched: onControlTouched,
            ),
          ),
        ),
        IgnorePointer(
          child: DelayedFade(
            isVisible: playback.isLoading,
            child: const Center(
              child: SizedBox.square(
                dimension: 48,
                child: CircularProgressIndicator(color: Colors.white),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
