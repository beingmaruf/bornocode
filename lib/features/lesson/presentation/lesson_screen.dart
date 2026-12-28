import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/sync/sync_store.dart';
import '../../../shared/message_view.dart';
import '../../courses/data/course_repository.dart';
import '../data/playback_repository.dart';
import 'lesson_notes.dart';
import 'lesson_playback.dart';
import 'player_view.dart';

class LessonScreen extends ConsumerWidget {
  const LessonScreen({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(lessonProvider(id));
    final item = state.value;
    if (item == null || item.lesson.isLocked) {
      return Scaffold(
        appBar: AppBar(),
        body: state.isLoading
            ? const Center(child: CircularProgressIndicator())
            : MessageView(
                icon: item == null ? Icons.search_off : Icons.lock_outline,
                title: item == null
                    ? 'This lesson is no longer available'
                    : 'Join the course to open this lesson',
              ),
      );
    }
    return _OpenLesson(key: ValueKey(id), item: item);
  }
}

class _OpenLesson extends ConsumerStatefulWidget {
  const _OpenLesson({required this.item, super.key});

  final LessonItem item;

  @override
  ConsumerState<_OpenLesson> createState() => _OpenLessonState();
}

class _OpenLessonState extends ConsumerState<_OpenLesson> {
  LessonPlayback? _playback;
  AppLifecycleListener? _lifecycle;
  bool _fullscreen = false;

  @override
  void initState() {
    super.initState();
    final lesson = widget.item.lesson;
    if (lesson.type == 'article') return;
    // Read now: progress is also saved while this screen is being closed.
    final store = ref.read(syncStoreProvider);
    final repository = ref.read(playbackRepositoryProvider);
    _playback = LessonPlayback(
      loadSources: () => repository.sources(lesson.id),
      save: (seconds, {required completed}) => store.saveProgress(
        lesson.id,
        positionSeconds: seconds,
        completed: completed,
      ),
      startAtSeconds: widget.item.progress?.positionSeconds ?? 0,
    );
    unawaited(_playback!.load());
    _lifecycle = AppLifecycleListener(onHide: _playback!.pause);
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    _playback?.dispose();
    if (_fullscreen) _applyFullscreen(false);
    super.dispose();
  }

  void _setFullscreen(bool value) {
    setState(() => _fullscreen = value);
    _applyFullscreen(value);
  }

  static void _applyFullscreen(bool value) {
    SystemChrome.setPreferredOrientations(
      value
          ? const [
              DeviceOrientation.landscapeLeft,
              DeviceOrientation.landscapeRight,
            ]
          : const [],
    );
    SystemChrome.setEnabledSystemUIMode(
      value ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final lesson = item.lesson;
    final playback = _playback;
    final player = playback == null
        ? null
        : PlayerView(
            playback: playback,
            isAudio: lesson.type == 'audio',
            isFullscreen: _fullscreen,
            onToggleFullscreen: () => _setFullscreen(!_fullscreen),
          );
    return PopScope(
      canPop: !_fullscreen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _setFullscreen(false);
      },
      child: Scaffold(
        appBar: _fullscreen ? null : AppBar(title: Text(lesson.title)),
        body: _fullscreen
            ? SafeArea(child: player!)
            : ListView(
                children: [
                  ?player,
                  if (lesson.content?.isNotEmpty ?? false)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: SelectableText(
                        lesson.content!,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ),
                  LessonNotes(
                    lessonId: lesson.id,
                    currentSecond: () => playback?.positionSeconds,
                    onOpenAt: (seconds) => playback?.seek(seconds),
                  ),
                ],
              ),
        bottomNavigationBar: _fullscreen ? null : _NextStep(item: item),
      ),
    );
  }
}

/// Marks a reading as done, then leads to the next lesson.
class _NextStep extends ConsumerWidget {
  const _NextStep({required this.item});

  final LessonItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lesson = item.lesson;
    final lessons =
        ref.watch(courseLessonsProvider(lesson.courseId)).value ?? const [];
    final following = lessons
        .where((l) => l.lesson.position > lesson.position && !l.lesson.isLocked)
        .firstOrNull;
    final Widget button;
    if (!item.isCompleted) {
      if (lesson.type != 'article') return const SizedBox.shrink();
      button = FilledButton(
        onPressed: () => ref
            .read(syncStoreProvider)
            .saveProgress(lesson.id, positionSeconds: 0, completed: true),
        child: const Text('Mark as done'),
      );
    } else if (following != null) {
      button = FilledButton(
        onPressed: () =>
            context.pushReplacement('/lesson/${following.lesson.id}'),
        child: Text(
          'Next: ${following.lesson.title}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      );
    } else {
      button = FilledButton.tonal(
        onPressed: () => context.pop(),
        child: const Text('Back to course'),
      );
    }
    return SafeArea(
      child: Padding(padding: const EdgeInsets.all(16), child: button),
    );
  }
}
