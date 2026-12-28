import 'package:bornocode_task/core/session/session_store.dart';
import 'package:bornocode_task/features/auth/domain/app_user.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The logged-in student, or null. Loading while the saved session is read.
/// Needs no connection, so a student who is offline stays logged in.
final currentUserProvider = StreamProvider<AppUser?>((ref) async* {
  final store = ref.watch(sessionStoreProvider);
  yield (await store.restore())?.user;
  yield* store.changes.map((session) => session?.user);
});
