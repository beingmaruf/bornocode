import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:bornocode_task/core/network/api_client.dart';
import 'package:bornocode_task/core/network/api_exception.dart';
import 'package:bornocode_task/core/sync/sync_phase.dart';
import 'package:bornocode_task/core/sync/sync_status.dart';
import 'package:bornocode_task/core/sync/sync_store.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Uploads local changes, then downloads server changes. One run at a time;
/// a request during a run causes exactly one more.
class SyncEngine {
  SyncEngine({
    required this._api,
    required this._store,
    this.debounce = const Duration(seconds: 2),
  });

  final ApiClient _api;
  final SyncStore _store;
  final Duration debounce;

  final status = ValueNotifier(const SyncStatus(SyncPhase.idle));

  /// Reasons for changes the server refused. Kept apart from [status], where
  /// the next run would replace a message before anyone could read it.
  Stream<String> get refusals => _refusals.stream;
  final _refusals = StreamController<String>.broadcast();

  Future<void>? _running;
  Timer? _timer;
  bool _again = false;
  bool _active = false;
  int _failures = 0;
  StreamSubscription<int>? _pending;

  /// Starts syncing for the student whose data is in the store.
  void start() {
    if (_active) return;
    _active = true;
    var last = 0;
    _pending = _store.watchPendingCount().listen((count) {
      // Failures schedule their own retry, so only new work counts here.
      if (count > last && _failures == 0) _schedule(debounce);
      last = count;
    });
    unawaited(sync());
  }

  /// Stops, and waits for a run in progress so nothing is written afterwards.
  Future<void> stop() async {
    _active = false;
    _timer?.cancel();
    await _pending?.cancel();
    await _running;
    _failures = 0;
    status.value = const SyncStatus(SyncPhase.idle);
  }

  Future<void> sync() {
    if (!_active) return Future.value();
    if (_running != null) {
      _again = true;
      return _running!;
    }
    _timer?.cancel();
    return _running = _loop().whenComplete(() => _running = null);
  }

  Future<void> _loop() async {
    do {
      _again = false;
      await _once();
    } while (_again && _active && _failures == 0);
  }

  Future<void> _once() async {
    status.value = const SyncStatus(SyncPhase.syncing);
    try {
      await _push();
      await _pull();
      if (!_active) return;
      await _store.markSynced();
      _failures = 0;
      status.value = const SyncStatus(SyncPhase.idle);
    } on ApiException catch (e) {
      _failures++;
      final offline =
          e.code == ApiException.offline || e.code == ApiException.timeout;
      status.value = SyncStatus(
        offline ? SyncPhase.offline : SyncPhase.failed,
        message: offline ? null : e.message,
      );
      if (_active && e.isRetryable) _schedule(e.retryAfter ?? _backoff());
    } catch (e, stack) {
      // Bad data must not crash the app: the student keeps the local copy.
      _failures++;
      debugPrint('Sync failed: $e\n$stack');
      status.value = const SyncStatus(
        SyncPhase.failed,
        message: 'Could not sync. Your work is saved on this device.',
      );
      if (_active) _schedule(_backoff());
    }
  }

  Future<void> _push() async {
    while (_active) {
      final batch = await _store.takeBatch();
      if (batch.isEmpty) break;
      final data = await _api.post(
        '/sync/push',
        data: {
          'mutations': [
            for (final m in batch)
              {
                'mutationId': m.mutationId,
                'type': m.type,
                'baseRev': ?m.baseRev,
                'data': jsonDecode(m.payload),
              },
          ],
        },
      ) as Map<String, dynamic>;
      final byId = {for (final m in batch) m.mutationId: m};
      var handled = 0;
      for (final r in (data['results'] as List).cast<Map<String, dynamic>>()) {
        final mutation = byId[r['mutationId']];
        if (mutation == null) continue;
        handled++;
        final refusal = await _store.applyResult(mutation, r);
        if (refusal != null) _refusals.add(refusal);
      }
      if (handled == 0) throw StateError('Push returned no matching results');
    }
  }

  Future<void> _pull() async {
    var restarted = false;
    var more = true;
    while (more && _active) {
      final cursor = await _store.cursor();
      try {
        final data = await _api.get(
          '/sync/pull',
          query: {'cursor': ?cursor},
        ) as Map<String, dynamic>;
        await _store.applyPage(
          data['changes'] as List,
          data['cursor'] as String,
        );
        more = data['hasMore'] as bool;
      } on ApiException catch (e) {
        if (e.code != 'INVALID_CURSOR' || restarted) rethrow;
        restarted = true;
        await _store.resetCursor();
      }
    }
  }

  void _schedule(Duration delay) {
    if (!_active) return;
    _timer?.cancel();
    _timer = Timer(delay, sync);
  }

  /// 4s, 8s, 16s ... up to 5 minutes, with jitter so that many phones coming
  /// back online do not all call the server at once.
  Duration _backoff() {
    final seconds = min(300, 2 << min(_failures, 8));
    return Duration(
      milliseconds: (seconds * 1000 * (0.75 + Random().nextDouble() / 2))
          .round(),
    );
  }

  Future<void> dispose() async {
    await stop();
    await _refusals.close();
    status.dispose();
  }
}

final syncEngineProvider = Provider<SyncEngine>((ref) {
  final engine = SyncEngine(
    api: ref.watch(apiClientProvider),
    store: ref.watch(syncStoreProvider),
  );
  ref.onDispose(engine.dispose);
  return engine;
});
