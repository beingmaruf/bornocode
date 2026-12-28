import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bornocode_task/core/sync/sync_socket.dart';
import 'package:flutter_test/flutter_test.dart';

/// Runs against a real server on this computer.
void main() {
  late HttpServer server;
  late StreamController<WebSocket> connections;
  late StreamIterator<WebSocket> phones;
  late SyncSocket socket;
  late List<String> events;
  String? token;

  setUp(() async {
    events = [];
    token = 'old';
    connections = StreamController();
    phones = StreamIterator(connections.stream);
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      final sent = request.headers.value('authorization');
      final phone = await WebSocketTransformer.upgrade(request);
      events.add('$sent');
      phone.listen((_) {}, onDone: () => events.add('left'));
      connections.add(phone);
    });
    socket = SyncSocket(
      url: Uri.parse('ws://127.0.0.1:${server.port}'),
      token: () => token,
      onConnected: () => events.add('connected'),
      onChanged: (entity) => events.add('changed $entity'),
      onRefused: () async {
        events.add('refused');
        token = token == null ? null : 'new';
      },
      retryDelay: (_) => const Duration(milliseconds: 20),
    );
  });

  tearDown(() async {
    socket.close();
    await server.close(force: true);
  });

  Future<WebSocket> nextPhone() async {
    await phones.moveNext().timeout(const Duration(seconds: 3));
    return phones.current;
  }

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 150));

  void send(WebSocket phone, String type, [Map<String, String>? data]) =>
      phone.add(jsonEncode({'type': type, 'data': ?data}));

  test('passes on what changed and ignores the rest', () async {
    socket.open();
    final phone = await nextPhone();
    send(phone, 'auth.ok');
    send(phone, 'sync.changed', {'entity': 'note'});
    send(phone, 'notification.created');
    await settle();
    expect(events, ['Bearer old', 'connected', 'changed note']);
  });

  test('connects again after a break', () async {
    socket.open();
    await (await nextPhone()).close(1001);
    send(await nextPhone(), 'auth.ok');
    await settle();
    expect(
      events,
      containsAllInOrder(['Bearer old', 'Bearer old', 'connected']),
    );
    expect(events, isNot(contains('refused')));
  });

  test('renews an expired token first', () async {
    socket.open();
    await (await nextPhone()).close(4401);
    await nextPhone();
    expect(events, containsAllInOrder(['refused', 'Bearer new']));
  });

  test('stays closed after leaving the app or logging out', () async {
    socket.open();
    await nextPhone();
    socket.close();
    await settle();
    expect(events, ['Bearer old', 'left']);

    token = null;
    socket.open();
    await settle();
    expect(events, hasLength(2));
  });

  test('keeps trying while the server cannot be reached', () async {
    final port = server.port;
    await server.close(force: true);
    socket.open();
    await settle();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
    server.listen((request) async {
      connections.add(await WebSocketTransformer.upgrade(request));
    });
    send(await nextPhone(), 'auth.ok');
    await settle();
    expect(events, ['connected']);
  });
}
