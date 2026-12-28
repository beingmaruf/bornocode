import 'package:bornocode_task/core/sync/sync_controller.dart';
import 'package:bornocode_task/features/auth/presentation/auth_state.dart';
import 'package:bornocode_task/features/auth/presentation/logout_notifier.dart';
import 'package:bornocode_task/features/downloads/presentation/storage_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final notifier = ref.read(logoutProvider.notifier);
    if (await notifier.logout() || !context.mounted) return;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out and lose progress?'),
        content: const Text(
          'Some of your progress or notes are saved only on this phone. '
          'Connect to the internet first to keep them.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Log out anyway'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Stay logged in'),
          ),
        ],
      ),
    );
    if (discard ?? false) await notifier.logout(discardUnsent: true);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).value;
    final allSaved = (ref.watch(pendingChangesProvider).value ?? 0) == 0;
    final isLoggingOut = ref.watch(logoutProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        children: [
          if (user != null)
            ListTile(
              leading: const CircleAvatar(child: Icon(Icons.person)),
              title: Text(user.name),
              subtitle: Text(user.email),
            ),
          ListTile(
            leading: Icon(
              allSaved
                  ? Icons.cloud_done_outlined
                  : Icons.cloud_upload_outlined,
            ),
            title: Text(
              allSaved ? 'Everything is saved online' : 'Saved on this phone',
            ),
            subtitle: allSaved
                ? null
                : const Text('Will upload when you are back online'),
          ),
          const StorageTile(),
          ListTile(
            leading: const Icon(Icons.receipt_long_outlined),
            title: const Text('My purchases'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/orders'),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Log out'),
            enabled: !isLoggingOut,
            onTap: () => _logout(context, ref),
          ),
        ],
      ),
    );
  }
}
