import 'package:bornocode_task/core/sync/sync_engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final messengerKeyProvider = Provider(
  (ref) => GlobalKey<ScaffoldMessengerState>(),
);

/// Shows sync messages on whichever screen is open, because sync runs in the
/// background.
final appMessagesProvider = Provider<void>((ref) {
  final messenger = ref.watch(messengerKeyProvider);
  final subscription = ref
      .watch(syncEngineProvider)
      .refusals
      .listen(
        (message) => messenger.currentState?.showSnackBar(
          SnackBar(content: Text(message)),
        ),
      );
  ref.onDispose(subscription.cancel);
});
