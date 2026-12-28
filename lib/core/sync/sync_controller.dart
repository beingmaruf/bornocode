import 'dart:async';

import 'package:bornocode_task/core/config/app_config.dart';
import 'package:bornocode_task/core/session/session_store.dart';
import 'package:bornocode_task/core/sync/sync_engine.dart';
import 'package:bornocode_task/core/sync/sync_socket.dart';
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
/// returns, when the app is opened again and when the server reports a change.
/// The app watches it for its lifetime; screens read the database and never
/// wait for it.
final syncLifecycleProvider = Provider<void>((ref) {
  final engine = ref.watch(syncEngineProvider);
  final store = ref.watch(syncStoreProvider);

  final downloads = ref.watch(downloadManagerProvider);
  final session = ref.watch(sessionStoreProvider);
  final socket = SyncSocket(
    url: Uri.parse(AppConfig.webSocketUrl),
    token: () => session.current?.accessToken,
    onConnected: engine.sync,
    onChanged: engine.serverChanged,
    // Any call to the API renews an expired token, or ends a closed session.
    onRefused: engine.sync,
  );

  // One at a time, so a quick logout and login cannot overlap.
  var queue = Future<void>.value();
  ref.listen(currentUserProvider, (previous, next) {
    if (next.isLoading || previous?.value?.id == next.value?.id) return;
    final AppUser? user = next.value;
    queue = queue.then((_) async {
      socket.close();
      await engine.stop();
      await downloads.pause();
      if (user == null) return;
      await store.openFor(user.id);
      engine.start();
      socket.open();
      unawaited(downloads.resume());
    });
  }, fireImmediately: true);

  final connection = Connectivity().onConnectivityChanged.listen((results) {
    if (results.contains(ConnectivityResult.none)) return;
    unawaited(engine.sync());
    // Before login there is nothing to continue.
    if (ref.read(currentUserProvider).value != null) {
      unawaited(downloads.resume());
      socket.open();
    }
  });
  final lifecycle = AppLifecycleListener(
    onResume: () {
      unawaited(engine.sync());
      if (ref.read(currentUserProvider).value != null) socket.open();
    },
    // Saves the battery. Opening the app again brings what was missed.
    onHide: socket.close,
  );
  ref.onDispose(() {
    connection.cancel();
    lifecycle.dispose();
    socket.close();
  });
});
