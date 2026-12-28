import 'dart:async';

import 'package:bornocode_task/core/database/app_database.dart';
import 'package:bornocode_task/core/sync/sync_engine.dart';
import 'package:bornocode_task/core/sync/sync_store.dart';
import 'package:bornocode_task/features/auth/data/auth_repository.dart';
import 'package:bornocode_task/features/downloads/data/download_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Logs out and removes the student's data from the phone. The state is true
/// while that is happening.
class LogoutNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  /// Returns false, without logging out, when some work could not be uploaded
  /// and [discardUnsent] was not given.
  Future<bool> logout({bool discardUnsent = false}) async {
    if (state) return true;
    state = true;
    final engine = ref.read(syncEngineProvider);
    final store = ref.read(syncStoreProvider);
    final database = ref.read(appDatabaseProvider);
    final auth = ref.read(authRepositoryProvider);
    final downloads = ref.read(downloadManagerProvider);
    try {
      if (!discardUnsent) {
        await engine.sync().timeout(
          const Duration(seconds: 5),
          onTimeout: () {},
        );
        if (await store.watchPendingCount().first > 0) return false;
      }
      await engine.stop();
      await downloads.removeAll();
      await auth.logout();
      await database.clearAll();
      return true;
    } finally {
      state = false;
    }
  }
}

final logoutProvider = NotifierProvider<LogoutNotifier, bool>(
  LogoutNotifier.new,
);
