import 'package:bornocode_task/features/downloads/data/download_manager.dart';
import 'package:bornocode_task/features/downloads/domain/download_state.dart';
import 'package:bornocode_task/features/downloads/presentation/download_providers.dart';
import 'package:bornocode_task/features/downloads/presentation/start_download.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Downloads a lesson, shows its progress, and removes it again.
class DownloadButton extends ConsumerWidget {
  const DownloadButton({required this.lessonId, super.key});

  final String lessonId;

  Future<void> _confirmRemove(BuildContext context, WidgetRef ref) async {
    final manager = ref.read(downloadManagerProvider);
    final remove = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove download?'),
        content: const Text('You will need internet to open this lesson.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (remove ?? false) await manager.remove(lessonId);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final download = ref.watch(
      downloadsProvider.select((all) => all.value?[lessonId]),
    );
    final manager = ref.read(downloadManagerProvider);
    final total = download?.totalBytes ?? 0;
    return switch (download?.state) {
      null => IconButton(
        tooltip: 'Download for offline',
        icon: const Icon(Icons.download_outlined),
        onPressed: () => startDownload(context, ref, [lessonId]),
      ),
      DownloadState.failed => IconButton(
        tooltip: 'Download failed. Try again',
        icon: Icon(
          Icons.error_outline,
          color: Theme.of(context).colorScheme.error,
        ),
        onPressed: () => manager.add([lessonId]),
      ),
      DownloadState.done => IconButton(
        tooltip: 'Downloaded. Remove',
        icon: Icon(
          Icons.download_done,
          color: Theme.of(context).colorScheme.primary,
        ),
        onPressed: () => _confirmRemove(context, ref),
      ),
      DownloadState.queued || DownloadState.downloading => IconButton(
        tooltip: 'Cancel download',
        onPressed: () => manager.remove(lessonId),
        icon: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                value: total == 0 ? 0 : download!.receivedBytes / total,
                backgroundColor: Theme.of(context)
                    .colorScheme
                    .surfaceContainerHighest,
              ),
            ),
            const Icon(Icons.close, size: 14),
          ],
        ),
      ),
    };
  }
}
