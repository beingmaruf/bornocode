import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/session/session_store.dart';
import '../domain/app_user.dart';

/// The logged-in student, or null. Loading while the saved session is read.
/// Needs no connection, so a student who is offline stays logged in.
final currentUserProvider = StreamProvider<AppUser?>((ref) async* {
  final store = ref.watch(sessionStoreProvider);
  yield (await store.restore())?.user;
  yield* store.changes.map((session) => session?.user);
});
