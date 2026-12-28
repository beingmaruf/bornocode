import 'package:bornocode_task/core/network/api_exception.dart';
import 'package:bornocode_task/features/downloads/data/download_manager.dart';
import 'package:bornocode_task/features/lesson/data/playback_repository.dart';
import 'package:bornocode_task/shared/format.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Above this, ask first: many students pay for mobile data by the megabyte.
const largeDownloadBytes = 50 * 1024 * 1024;

/// Queues lessons for download, after confirming a large total size.
Future<void> startDownload(
  BuildContext context,
  WidgetRef ref,
  List<String> lessonIds,
) async {
  final manager = ref.read(downloadManagerProvider);
  final repository = ref.read(playbackRepositoryProvider);
  int bytes;
  try {
    final sources = await Future.wait(lessonIds.map(repository.downloadSource));
    bytes = sources.fold(0, (sum, source) => sum + source.sizeBytes);
  } on ApiException {
    // Offline: the size is unknown, and the queue waits for a connection.
    bytes = 0;
  }
  if (bytes >= largeDownloadBytes) {
    if (!context.mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Download ${formatBytes(bytes)}?'),
        content: const Text(
          'This uses your data and space on this phone. '
          'Keep the app open until it is finished.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Download'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
  }
  await manager.add(lessonIds);
}
