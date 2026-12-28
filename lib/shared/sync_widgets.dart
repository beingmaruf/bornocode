import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/sync/sync_controller.dart';
import '../core/sync/sync_engine.dart';
import 'message_view.dart';

/// Tells the student when they are seeing saved content. Hidden otherwise.
class SyncBanner extends ConsumerWidget {
  const SyncBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(syncStatusProvider);
    final text = switch (status.phase) {
      SyncPhase.offline => 'You are offline. Your progress is saved here.',
      SyncPhase.failed => status.message ?? 'Could not sync. Trying again.',
      _ => null,
    };
    if (text == null) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Icon(
              Icons.cloud_off_outlined,
              size: 20,
              color: scheme.onSecondaryContainer,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                text,
                style: TextStyle(color: scheme.onSecondaryContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shows [empty] only when the first download is done. Before that, "you have
/// no courses" would be wrong, so it shows loading or a way to retry.
class EmptyOrFirstSync extends ConsumerWidget {
  const EmptyOrFirstSync({required this.empty, super.key});

  final Widget empty;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final synced = ref.watch(lastSyncedProvider);
    if (synced.value != null) return empty;
    final phase = ref.watch(syncStatusProvider).phase;
    if (phase == SyncPhase.offline || phase == SyncPhase.failed) {
      return MessageView(
        icon: Icons.cloud_off_outlined,
        title: 'Could not load your courses',
        body: 'Connect once to download them. After that they open offline.',
        actionLabel: 'Try again',
        onAction: ref.read(syncEngineProvider).sync,
      );
    }
    return const Center(child: CircularProgressIndicator());
  }
}
