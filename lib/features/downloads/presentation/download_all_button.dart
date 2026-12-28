import 'package:bornocode_task/features/courses/domain/lesson_item.dart';
import 'package:bornocode_task/features/downloads/data/download_manager.dart';
import 'package:bornocode_task/features/downloads/presentation/download_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Prepares a whole course for offline use. Hidden when nothing is left to do.
class DownloadAllButton extends ConsumerWidget {
  const DownloadAllButton({required this.lessons, super.key});

  final List<LessonItem> lessons;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final downloads = ref.watch(downloadsProvider).value;
    if (downloads == null) return const SizedBox.shrink();
    final missing = [
      for (final item in lessons)
        if (item.canDownload && !downloads.containsKey(item.lesson.id))
          item.lesson.id,
    ];
    if (missing.isEmpty) return const SizedBox.shrink();
    return TextButton.icon(
      icon: const Icon(Icons.download_outlined),
      label: const Text('Download all'),
      onPressed: () => ref.read(downloadManagerProvider).add(missing),
    );
  }
}
