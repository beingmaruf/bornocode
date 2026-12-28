import 'package:bornocode_task/core/sync/sync_controller.dart';
import 'package:bornocode_task/core/sync/sync_engine.dart';
import 'package:bornocode_task/core/sync/sync_phase.dart';
import 'package:bornocode_task/core/sync/sync_status_notifier.dart';
import 'package:bornocode_task/shared/message_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
