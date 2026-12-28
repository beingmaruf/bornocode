import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether the video fills the screen, turned sideways.
class FullscreenNotifier extends Notifier<bool> {
  @override
  bool build() {
    // Leaving the lesson must not leave the phone locked sideways.
    ref.onDispose(() => _apply(false));
    return false;
  }

  void set(bool value) {
    state = value;
    _apply(value);
  }

  void _apply(bool value) {
    SystemChrome.setPreferredOrientations(
      value
          ? const [
              DeviceOrientation.landscapeLeft,
              DeviceOrientation.landscapeRight,
            ]
          // An empty list would allow every direction and leave it sideways.
          : const [DeviceOrientation.portraitUp],
    );
    SystemChrome.setEnabledSystemUIMode(
      value ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
    );
  }
}

final fullscreenProvider =
    NotifierProvider.autoDispose<FullscreenNotifier, bool>(
      FullscreenNotifier.new,
    );
