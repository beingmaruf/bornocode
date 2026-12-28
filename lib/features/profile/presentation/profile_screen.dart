import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/sync/sync_controller.dart';
import '../../../core/sync/sync_store.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/presentation/auth_state.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _loggingOut = false;

  Future<void> _logout() async {
    setState(() => _loggingOut = true);
    // Read before waiting: logging out removes this screen.
    final engine = ref.read(syncEngineProvider);
    final store = ref.read(syncStoreProvider);
    final database = ref.read(appDatabaseProvider);
    final auth = ref.read(authRepositoryProvider);

    await engine.sync().timeout(const Duration(seconds: 5), onTimeout: () {});
    final unsent = await store.watchPendingCount().first;
    if (unsent > 0 && !(mounted && await _confirmLoss())) {
      if (mounted) setState(() => _loggingOut = false);
      return;
    }
    await engine.stop();
    await auth.logout();
    await database.clearAll();
    if (mounted) setState(() => _loggingOut = false);
  }

  Future<bool> _confirmLoss() async {
    final confirmed = await showDialog<bool>(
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
    return confirmed ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider).value;
    final unsent = ref.watch(pendingChangesProvider).value ?? 0;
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
              unsent == 0
                  ? Icons.cloud_done_outlined
                  : Icons.cloud_upload_outlined,
            ),
            title: Text(
              unsent == 0
                  ? 'Everything is saved online'
                  : 'Saved on this phone',
            ),
            subtitle: unsent == 0
                ? null
                : const Text('Will upload when you are back online'),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Log out'),
            enabled: !_loggingOut,
            onTap: _logout,
          ),
        ],
      ),
    );
  }
}
