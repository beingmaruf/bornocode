import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/domain/app_user.dart';
import '../../features/auth/presentation/auth_state.dart';
import '../network/api_client.dart';
import 'sync_engine.dart';
import 'sync_store.dart';

final syncEngineProvider = Provider<SyncEngine>((ref) {
  final engine = SyncEngine(
    api: ref.watch(apiClientProvider),
    store: ref.watch(syncStoreProvider),
  );
  ref.onDispose(engine.dispose);
  return engine;
});

final pendingChangesProvider = StreamProvider<int>(
  (ref) => ref.watch(syncStoreProvider).watchPendingCount(),
);

final lastSyncedProvider = StreamProvider<DateTime?>(
  (ref) => ref.watch(syncStoreProvider).watchLastSyncedAt(),
);

final syncStatusProvider = NotifierProvider<SyncStatusNotifier, SyncStatus>(
  SyncStatusNotifier.new,
);

class SyncStatusNotifier extends Notifier<SyncStatus> {
  @override
  SyncStatus build() {
    final status = ref.watch(syncEngineProvider).status;
    void update() => state = status.value;
    status.addListener(update);
    ref.onDispose(() => status.removeListener(update));
    return status.value;
  }
}

/// Runs sync while a student is logged in: at start, when the connection
/// returns and when the app is opened again. The app watches it for its
/// lifetime; screens read the database and never wait for it.
final syncLifecycleProvider = Provider<void>((ref) {
  final engine = ref.watch(syncEngineProvider);
  final store = ref.watch(syncStoreProvider);

  // One at a time, so a quick logout and login cannot overlap.
  var queue = Future<void>.value();
  ref.listen(currentUserProvider, (previous, next) {
    if (next.isLoading || previous?.value?.id == next.value?.id) return;
    final AppUser? user = next.value;
    queue = queue.then((_) async {
      await engine.stop();
      if (user == null) return;
      await store.openFor(user.id);
      engine.start();
    });
  }, fireImmediately: true);

  final connection = Connectivity().onConnectivityChanged.listen((results) {
    if (!results.contains(ConnectivityResult.none)) unawaited(engine.sync());
  });
  final lifecycle = AppLifecycleListener(onResume: engine.sync);
  ref.onDispose(() {
    connection.cancel();
    lifecycle.dispose();
  });
});
