import 'package:bornocode_task/features/courses/domain/lesson_item.dart';
import 'package:bornocode_task/features/lesson/presentation/controls_notifier.dart';
import 'package:bornocode_task/features/lesson/presentation/fullscreen_notifier.dart';
import 'package:bornocode_task/features/lesson/presentation/guide_notifier.dart';
import 'package:bornocode_task/features/lesson/presentation/lesson_notes.dart';
import 'package:bornocode_task/features/lesson/presentation/lesson_playback_provider.dart';
import 'package:bornocode_task/features/lesson/presentation/next_step_button.dart';
import 'package:bornocode_task/features/lesson/presentation/player_guide.dart';
import 'package:bornocode_task/features/lesson/presentation/player_hint_view.dart';
import 'package:bornocode_task/features/lesson/presentation/player_tap_area.dart';
import 'package:bornocode_task/features/lesson/presentation/player_view.dart';
import 'package:bornocode_task/features/lesson/presentation/swipe_dimmed.dart';
import 'package:bornocode_task/features/lesson/presentation/swipe_to_fullscreen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A lesson the student may open: player or text, notes and the next step.
class OpenLessonView extends ConsumerWidget {
  const OpenLessonView({required this.item, super.key});

  final LessonItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lesson = item.lesson;
    final isFullscreen = ref.watch(fullscreenProvider);
    final fullscreen = ref.read(fullscreenProvider.notifier);
    final controls = ref.read(controlsProvider(lesson.id).notifier);
    final playback = lesson.type == 'article'
        ? null
        : ref.watch(lessonPlaybackProvider(lesson.id));
    final isAudio = lesson.type == 'audio';
    final guide = guideProvider(isFullscreen);
    if (playback != null && !isAudio) {
      // The video waits for the explanation, and starts when it is over.
      ref.listen(guide, (previous, next) {
        if (next.value ?? false) {
          playback.hold();
        } else if (previous?.value ?? false) {
          playback.start();
        }
      });
    }
    void toggleFullscreen() => fullscreen.set(!isFullscreen);
    final view = playback == null
        ? null
        : PlayerView(
            playback: playback,
            isAudio: isAudio,
            isFullscreen: isFullscreen,
            showControls: ref.watch(controlsProvider(lesson.id)),
            onToggleFullscreen: toggleFullscreen,
            tapArea: PlayerTapArea(playback: playback, onTap: controls.toggle),
            overlays: [
              const PlayerHintView(),
              if (!isAudio && (ref.watch(guide).value ?? false))
                PlayerGuide(
                  isFullscreen: isFullscreen,
                  onClose: ref.read(guide.notifier).close,
                ),
            ],
            onControlTouched: controls.keepOpen,
          );
    final player = view == null || isAudio
        ? view
        : SwipeToFullscreen(
            isFullscreen: isFullscreen,
            onToggle: toggleFullscreen,
            onVolumeTouched: () => playback!.setMuted(false),
            child: view,
          );
    if (isFullscreen && player != null) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (_, _) => fullscreen.set(false),
        // Black beside the camera cutout too, also in the light theme.
        child: Scaffold(
          backgroundColor: Colors.black,
          body: SafeArea(child: player),
        ),
      );
    }
    final theme = Theme.of(context);
    return Scaffold(
      // A video or audio lesson has its back button on the player.
      appBar: player == null ? AppBar(title: Text(lesson.title)) : null,
      // Laid out from the bottom, so that the video is painted last and can grow
      // over the notes.
      body: Column(
        verticalDirection: VerticalDirection.up,
        children: [
          Expanded(
            child: SwipeDimmed(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  if (player != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                      child: Text(
                        lesson.title,
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                  if (lesson.content?.isNotEmpty ?? false)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: MarkdownBody(
                        data: lesson.content!,
                        selectable: true,
                        styleSheet: MarkdownStyleSheet(
                          p: theme.textTheme.bodyLarge,
                        ),
                      ),
                    ),
                  LessonNotes(
                    lessonId: lesson.id,
                    currentSecond: () => playback?.positionSeconds,
                    onOpenAt: (seconds) => playback?.seek(seconds),
                  ),
                ],
              ),
            ),
          ),
          if (player != null)
            AnnotatedRegion(
              value: SystemUiOverlayStyle.light,
              child: ColoredBox(
                color: Colors.black,
                child: SafeArea(
                  bottom: false,
                  child: Center(
                    heightFactor: 1,
                    // Leaves room for the notes on a wide screen, and while
                    // the phone is still turning back from full screen.
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.sizeOf(context).height * 0.6,
                      ),
                      child: player,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: SwipeDimmed(child: NextStepButton(item: item)),
    );
  }
}
