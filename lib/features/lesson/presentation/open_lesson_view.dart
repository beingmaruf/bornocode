import 'package:bornocode_task/features/courses/domain/lesson_item.dart';
import 'package:bornocode_task/features/lesson/presentation/fullscreen_notifier.dart';
import 'package:bornocode_task/features/lesson/presentation/lesson_notes.dart';
import 'package:bornocode_task/features/lesson/presentation/lesson_playback_provider.dart';
import 'package:bornocode_task/features/lesson/presentation/next_step_button.dart';
import 'package:bornocode_task/features/lesson/presentation/player_view.dart';
import 'package:flutter/material.dart';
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
    final playback = lesson.type == 'article'
        ? null
        : ref.watch(lessonPlaybackProvider(lesson.id));
    final player = playback == null
        ? null
        : PlayerView(
            playback: playback,
            isAudio: lesson.type == 'audio',
            isFullscreen: isFullscreen,
            onToggleFullscreen: () => fullscreen.set(!isFullscreen),
          );
    return PopScope(
      canPop: !isFullscreen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) fullscreen.set(false);
      },
      child: Scaffold(
        appBar: isFullscreen ? null : AppBar(title: Text(lesson.title)),
        body: isFullscreen && player != null
            ? SafeArea(child: player)
            : ListView(
                children: [
                  ?player,
                  if (lesson.content?.isNotEmpty ?? false)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: MarkdownBody(
                        data: lesson.content!,
                        selectable: true,
                        styleSheet: MarkdownStyleSheet(
                          p: Theme.of(context).textTheme.bodyLarge,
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
        bottomNavigationBar: isFullscreen ? null : NextStepButton(item: item),
      ),
    );
  }
}
