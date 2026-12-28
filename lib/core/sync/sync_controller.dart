import 'dart:async';

import 'package:bornocode_task/core/sync/sync_engine.dart';
import 'package:bornocode_task/core/sync/sync_store.dart';
import 'package:bornocode_task/features/auth/domain/app_user.dart';
import 'package:bornocode_task/features/auth/presentation/auth_state.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:bornocode_task/features/downloads/data/download_manager.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final pendingChangesProvider = StreamProvider<int>(
  (ref) => ref.watch(syncStoreProvider).watchPendingCount(),
);

final lastSyncedProvider = StreamProvider<DateTime?>(
  (ref) => ref.watch(syncStoreProvider).watchLastSyncedAt(),
);

/// Runs sync while a student is logged in: at start, when the connection
/// returns and when the app is opened again. The app watches it for its
/// lifetime; screens read the database and never wait for it.
final syncLifecycleProvider = Provider<void>((ref) {
  final engine = ref.watch(syncEngineProvider);
  final store = ref.watch(syncStoreProvider);

  final downloads = ref.watch(downloadManagerProvider);

  // One at a time, so a quick logout and login cannot overlap.
  var queue = Future<void>.value();
  ref.listen(currentUserProvider, (previous, next) {
    if (next.isLoading || previous?.value?.id == next.value?.id) return;
    final AppUser? user = next.value;
    queue = queue.then((_) async {
      await engine.stop();
      await downloads.pause();
      if (user == null) return;
      await store.openFor(user.id);
      engine.start();
      unawaited(downloads.resume());
    });
  }, fireImmediately: true);

  final connection = Connectivity().onConnectivityChanged.listen((results) {
    if (results.contains(ConnectivityResult.none)) return;
    unawaited(engine.sync());
    // Before login there is nothing to continue.
    if (ref.read(currentUserProvider).value != null) {
      unawaited(downloads.resume());
    }
  });
  final lifecycle = AppLifecycleListener(onResume: engine.sync);
  ref.onDispose(() {
    connection.cancel();
    lifecycle.dispose();
  });
});
