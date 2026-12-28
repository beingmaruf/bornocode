import 'dart:async';

import 'package:bornocode_task/features/lesson/presentation/player_hint.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The hint on the video. It leaves by itself.
class PlayerHintNotifier extends Notifier<PlayerHint?> {
  static const _hideAfter = Duration(milliseconds: 800);

  Timer? _timer;

  @override
  PlayerHint? build() {
    ref.onDispose(() => _timer?.cancel());
    return null;
  }

  void show(PlayerHint hint) {
    state = hint;
    _timer?.cancel();
    _timer = Timer(_hideAfter, () => state = null);
  }
}

final playerHintProvider =
    NotifierProvider.autoDispose<PlayerHintNotifier, PlayerHint?>(
      PlayerHintNotifier.new,
    );
