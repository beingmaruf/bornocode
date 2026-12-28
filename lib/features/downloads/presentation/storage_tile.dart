import 'package:bornocode_task/features/downloads/data/download_manager.dart';
import 'package:bornocode_task/features/downloads/presentation/download_providers.dart';
import 'package:bornocode_task/shared/format.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// How much space downloads use, with a way to free it.
class StorageTile extends ConsumerWidget {
  const StorageTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final downloads = ref.watch(downloadsProvider).value?.values ?? const [];
    final bytes = downloads.fold(0, (sum, d) => sum + d.receivedBytes);
    return ListTile(
      leading: const Icon(Icons.folder_outlined),
      title: const Text('Downloads'),
      subtitle: Text(
        downloads.isEmpty
            ? 'No lessons on this phone'
            : '${downloads.length} lessons, ${formatBytes(bytes)}',
      ),
      trailing: downloads.isEmpty
          ? null
          : TextButton(
              onPressed: ref.read(downloadManagerProvider).removeAll,
              child: const Text('Remove all'),
            ),
    );
  }
}
