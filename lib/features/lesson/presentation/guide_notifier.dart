import 'package:bornocode_task/features/lesson/data/guide_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether to explain the gestures of the player. Once for the normal view and
/// once for full screen, because they differ.
class GuideNotifier extends AsyncNotifier<bool> {
  GuideNotifier(this.isFullscreen);

  final bool isFullscreen;

  String get _name => isFullscreen ? 'player_fullscreen' : 'player';

  @override
  Future<bool> build() async =>
      !await ref.watch(guideStoreProvider).isSeen(_name);

  Future<void> close() async {
    final store = ref.read(guideStoreProvider);
    state = const AsyncData(false);
    await store.markSeen(_name);
  }
}

final guideProvider = AsyncNotifierProvider.autoDispose
    .family<GuideNotifier, bool, bool>(GuideNotifier.new);
