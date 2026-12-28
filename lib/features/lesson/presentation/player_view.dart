import 'package:bornocode_task/app/theme.dart';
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
    required this.onTap,
    required this.onControlTouched,
    super.key,
  });

  /// The player is dark in both themes, because it sits on a picture.
  static final _theme = buildTheme(Brightness.dark).copyWith(
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: Colors.white),
    ),
  );

  static const _swipeSpeed = 200;

  final LessonPlayback playback;
  final bool isAudio;
  final bool isFullscreen;
  final bool showControls;
  final VoidCallback onToggleFullscreen;
  final VoidCallback onTap;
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
            return player == null || playback.error != null
                ? Stack(
                    children: [
                      PlayerMessage(playback: playback),
                      const BackButton(),
                    ],
                  )
                : _player(context, player);
          },
        ),
      ),
    );
    return isFullscreen ? view : AspectRatio(aspectRatio: 16 / 9, child: view);
  }

  /// Up fills the screen, down leaves it again.
  void _onSwipe(DragEndDetails details) {
    final speed = details.primaryVelocity ?? 0;
    final isMeant = isFullscreen ? speed > _swipeSpeed : speed < -_swipeSpeed;
    if (isMeant) onToggleFullscreen();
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
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      onVerticalDragEnd: isAudio ? null : _onSwipe,
      child: Stack(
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
          if (value.isBuffering && !value.isCompleted)
            const IgnorePointer(
              child: Center(
                child: SizedBox.square(
                  dimension: 64,
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
