import 'dart:async';

import 'package:bornocode_task/features/lesson/presentation/lesson_playback_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether the buttons are shown on top of the video. While it plays they
/// leave by themselves; while it is paused only a tap hides them, so that the
/// student can read the picture.
class ControlsNotifier extends Notifier<bool> {
  ControlsNotifier(this.lessonId);

  static const _hideAfter = Duration(seconds: 3);

  final String lessonId;
  Timer? _timer;

  @override
  bool build() {
    ref.onDispose(() => _timer?.cancel());
    return true;
  }

  void toggle() => state ? _hide() : keepOpen();

  /// Called on every touch of a button, to start the waiting again.
  void keepOpen() {
    state = true;
    _timer?.cancel();
    _timer = Timer(_hideAfter, () {
      if (ref.read(lessonPlaybackProvider(lessonId)).isActive) _hide();
    });
  }

  void _hide() {
    _timer?.cancel();
    state = false;
  }
}

final controlsProvider = NotifierProvider.autoDispose
    .family<ControlsNotifier, bool, String>(ControlsNotifier.new);
