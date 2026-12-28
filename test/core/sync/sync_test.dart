import 'dart:convert';
import 'dart:typed_data';

import 'package:bornocode_task/core/database/app_database.dart';
import 'package:bornocode_task/core/network/api_client.dart';
import 'package:bornocode_task/core/sync/sync_engine.dart';
import 'package:bornocode_task/core/sync/sync_phase.dart';
import 'package:bornocode_task/core/sync/sync_store.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

/// Just enough of the real server: remembers mutation ids and note revisions.
class _Server implements HttpClientAdapter {
  bool online = true;
  bool loseNextPushReply = false;
  Map<String, dynamic>? rejectWith;
  int rev = 100;
  final received = <Map<String, dynamic>>[];
  final done = <String, Map<String, dynamic>>{};
  final notes = <String, Map<String, dynamic>>{};
  List<Map<String, dynamic>> changes = [];
  final cursors = <String?>[];

  Map<String, dynamic> _apply(Map<String, dynamic> m) {
    Map<String, dynamic> result(String status, Object? record, [Object? e]) => {
      'mutationId': m['mutationId'],
      'status': status,
      'duplicate': false,
      'record': record,
      'error': e,
    };
    if (rejectWith != null) return result('rejected', null, rejectWith);
    final data = m['data'] as Map<String, dynamic>;
    const time = '2026-12-28T10:00:00.000Z';
    switch (m['type']) {
      case 'progress.upsert':
        return result('applied', {
          'id': 'p-${data['lessonId']}',
          'lessonId': data['lessonId'],
          'positionSeconds': data['positionSeconds'],
          'status': data['completed'] == true ? 'completed' : 'in_progress',
          'rev': ++rev,
          'clientUpdatedAt': data['clientUpdatedAt'],
          'updatedAt': time,
        });
      case 'note.upsert':
        final current = notes[data['id']];
        if (current != null && m['baseRev'] != current['rev']) {
          return result('conflict', current);
        }
        return result(
          'applied',
          notes[data['id'] as String] = {
            ...data,
            'rev': ++rev,
            'createdAt': time,
            'updatedAt': time,
          },
        );
      default:
        return result('applied', null);
    }
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    DioException offline() =>
        DioException(requestOptions: o, type: DioExceptionType.connectionError);
    if (!online) throw offline();
    Object data;
    if (o.path == '/sync/push') {
      final results = <Object>[];
      for (final m
          in ((o.data as Map)['mutations'] as List)
              .cast<Map<String, dynamic>>()) {
        received.add(m);
        results.add(done[m['mutationId'] as String] ??= _apply(m));
      }
      if (loseNextPushReply) {
        loseNextPushReply = false;
        throw offline();
      }
      data = {'results': results};
    } else {
      cursors.add(o.queryParameters['cursor'] as String?);
      data = {'changes': changes, 'cursor': 'c${++rev}', 'hasMore': false};
      changes = [];
    }
    return ResponseBody.fromString(
      jsonEncode({'success': true, 'data': data}),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late AppDatabase db;
  late SyncStore store;
  late SyncEngine engine;
  late _Server server;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    store = SyncStore(db);
    await store.openFor('student-1');
    server = _Server();
    engine = SyncEngine(
      api: ApiClient(Dio()..httpClientAdapter = server),
      store: store,
      debounce: const Duration(hours: 1),
    );
  });

  tearDown(() async {
    await engine.dispose();
    await db.close();
  });

  Future<int> pending() => store.watchPendingCount().first;

  Future<void> sync() async {
    engine.start();
    await engine.sync();
  }

  test('offline progress is kept, merged and uploaded on reconnect', () async {
    server.online = false;
    for (final second in [10, 20, 30]) {
      await store.saveProgress('l1', positionSeconds: second);
    }
    await sync();
    expect(engine.status.value.phase, SyncPhase.offline);
    expect(await pending(), 1);

    server.online = true;
    await engine.sync();
    expect(engine.status.value.phase, SyncPhase.idle);
    expect(await pending(), 0);
    expect(server.received.single['data']['positionSeconds'], 30);
  });

  test('a lost reply is retried with the same id, not applied twice', () async {
    server.loseNextPushReply = true;
    await store.saveNote(id: 'n1', lessonId: 'l1', body: 'first');
    await sync();
    expect(await pending(), 1);

    // Edited while it is unknown whether the first upload arrived.
    await store.saveNote(id: 'n1', lessonId: 'l1', body: 'second');
    await engine.sync();

    expect(server.received[0]['mutationId'], server.received[1]['mutationId']);
    expect(server.notes['n1']!['body'], 'second');
    expect((await db.select(db.notes).get()).single.body, 'second');
    expect(await pending(), 0);
  });

  test('watching a finished lesson again keeps it finished', () async {
    await store.saveProgress('l1', positionSeconds: 30, completed: true);
    await store.saveProgress('l1', positionSeconds: 3);
    await sync();
    expect(server.received.single['data']['completed'], true);
    final row = await db.select(db.progressEntries).getSingle();
    expect(row.completed, isTrue);
    expect(row.positionSeconds, 3);
  });

  test('a note conflict keeps both texts', () async {
    await store.saveNote(id: 'n1', lessonId: 'l1', body: 'mine');
    await sync();
    server.notes['n1'] = {
      ...server.notes['n1']!,
      'body': 'from tablet',
      'rev': 999,
    };
    await store.saveNote(id: 'n1', lessonId: 'l1', body: 'from phone');
    await engine.sync();

    final bodies = (await db.select(db.notes).get()).map((n) => n.body);
    expect(bodies, unorderedEquals(['from tablet', 'from phone']));
    expect(await pending(), 0);
  });

  test('a refused enrollment is undone and explained', () async {
    server.rejectWith = {
      'code': 'PAYMENT_REQUIRED',
      'message': 'Buy this course first',
    };
    final refusals = <String>[];
    engine.refusals.listen(refusals.add);
    await store.enroll('c1');
    await sync();
    expect(await db.select(db.enrollments).get(), isEmpty);
    expect(refusals, ['Buy this course first']);
    expect(await pending(), 0);
  });

  test('server data does not overwrite a change not yet uploaded', () async {
    await store.saveProgress('l1', positionSeconds: 50);
    await store.applyPage([
      {
        'entity': 'progress',
        'id': 'p1',
        'op': 'upsert',
        'record': {
          'id': 'p1',
          'lessonId': 'l1',
          'positionSeconds': 5,
          'status': 'in_progress',
          'clientUpdatedAt': '2026-01-01T00:00:00Z',
        },
      },
    ], 'c1');
    expect(
      (await db.select(db.progressEntries).getSingle()).positionSeconds,
      50,
    );
  });

  test('a delete from the server removes the local row', () async {
    await store.applyPage([
      {
        'entity': 'bookmark',
        'id': 'b1',
        'op': 'upsert',
        'record': {
          'id': 'b1',
          'courseId': 'c1',
          'createdAt': '2026-01-01T00:00:00Z',
        },
      },
    ], 'c1');
    await store.applyPage([
      {'entity': 'bookmark', 'id': 'b1', 'op': 'delete', 'record': null},
    ], 'c2');
    expect(await db.select(db.bookmarks).get(), isEmpty);
    expect(await store.cursor(), 'c2');
  });

  test('the next sync continues from the saved cursor', () async {
    await sync();
    final saved = await store.cursor();
    await engine.sync();
    expect(server.cursors.first, isNull);
    expect(server.cursors.last, saved);
  });

  group('downloads only when there may be something new:', () {
    late SyncEngine quick;

    setUp(() async {
      quick = SyncEngine(
        api: ApiClient(Dio()..httpClientAdapter = server),
        store: store,
        debounce: Duration.zero,
        quiet: const Duration(milliseconds: 300),
      )..start();
      await quick.sync();
      server.cursors.clear();
    });
    tearDown(() => quick.dispose());

    Future<void> settle([int milliseconds = 100]) =>
        Future<void>.delayed(Duration(milliseconds: milliseconds));

    test('saving progress only uploads', () async {
      await store.saveProgress('l1', positionSeconds: 10);
      await settle();
      expect(server.received, hasLength(1));
      expect(await pending(), 0);
      expect(server.cursors, isEmpty);
    });

    test('a change made elsewhere is downloaded at once', () async {
      quick.serverChanged('note');
      await settle();
      expect(server.cursors, hasLength(1));
    });

    test('the echo of an upload waits until the uploads pause', () async {
      for (final seconds in [10, 20, 30]) {
        await store.saveProgress('l1', positionSeconds: seconds);
        await settle();
        quick.serverChanged('progress');
      }
      await settle();
      expect(server.cursors, isEmpty);
      await settle(400);
      expect(server.cursors, hasLength(1));
    });

    test('enrolling also downloads the unlocked lessons', () async {
      await store.enroll('c1');
      await settle();
      expect(server.cursors, hasLength(1));
    });
  });

  test('unsent work survives logging in again, but not a new user', () async {
    await store.saveProgress('l1', positionSeconds: 10);
    await store.openFor('student-1');
    expect(await pending(), 1);
    await store.openFor('student-2');
    expect(await pending(), 0);
    expect(await db.select(db.progressEntries).get(), isEmpty);
  });
}
