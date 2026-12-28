import 'dart:async';

import 'package:bornocode_task/core/sync/sync_store.dart';
import 'package:bornocode_task/features/courses/data/course_repository.dart';
import 'package:bornocode_task/features/lesson/data/playback_repository.dart';
import 'package:bornocode_task/features/lesson/presentation/lesson_playback.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The player of one lesson. Lives while the lesson is open: closing the
/// lesson stops it and saves the position.
final lessonPlaybackProvider = Provider.autoDispose
    .family<LessonPlayback, String>((ref, lessonId) {
      final store = ref.watch(syncStoreProvider);
      final repository = ref.watch(playbackRepositoryProvider);
      // Read once: saving progress must not restart the player.
      final saved = ref.read(lessonProvider(lessonId)).value?.progress;
      final playback = LessonPlayback(
        loadSources: () => repository.sources(lessonId),
        save: (seconds, {required completed}) => store.saveProgress(
          lessonId,
          positionSeconds: seconds,
          completed: completed,
        ),
        startAtSeconds: saved?.positionSeconds ?? 0,
      );
      final lifecycle = AppLifecycleListener(onHide: playback.pause);
      ref.onDispose(() {
        lifecycle.dispose();
        playback.dispose();
      });
      unawaited(playback.load());
      return playback;
    });
