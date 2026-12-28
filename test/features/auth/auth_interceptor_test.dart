import 'dart:convert';
import 'dart:typed_data';

import 'package:bornocode_task/core/network/api_client.dart';
import 'package:bornocode_task/core/network/api_exception.dart';
import 'package:bornocode_task/core/session/session.dart';
import 'package:bornocode_task/core/session/session_store.dart';
import 'package:bornocode_task/features/auth/domain/app_user.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeServer implements HttpClientAdapter {
  _FakeServer(this.handle);

  final Future<ResponseBody> Function(RequestOptions) handle;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => handle(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(int status, Object body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

ResponseBody _error(String code) => _json(401, {
  'success': false,
  'error': {'code': code, 'message': code},
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SessionStore store;
  var refreshes = 0;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    refreshes = 0;
    store = SessionStore(const FlutterSecureStorage());
    await store.save(
      const Session(
        user: AppUser(id: 'u', name: 'S', email: 's@x.y', role: 'student'),
        accessToken: 'old',
        refreshToken: 'r1',
      ),
    );
  });

  ApiClient client(Future<ResponseBody> Function(RequestOptions) onRefresh) {
    final api = ApiClient.create(store);
    api.dio.httpClientAdapter = _FakeServer((o) async {
      if (o.path == '/auth/refresh') {
        refreshes++;
        await Future<void>.delayed(const Duration(milliseconds: 20));
        return onRefresh(o);
      }
      return o.headers['Authorization'] == 'Bearer new'
          ? _json(200, {'success': true, 'data': 'ok'})
          : _error('TOKEN_EXPIRED');
    });
    return api;
  }

  test('requests that expire together share one refresh and succeed', () async {
    final api = client(
      (_) async => _json(200, {
        'success': true,
        'data': {'accessToken': 'new', 'refreshToken': 'r2'},
      }),
    );
    final results = await Future.wait([
      api.get('/a'),
      api.get('/b'),
      api.get('/c'),
    ]);
    expect(results, ['ok', 'ok', 'ok']);
    expect(refreshes, 1);
    expect(store.current!.refreshToken, 'r2');
  });

  test('losing the connection during refresh keeps the session', () async {
    final api = client(
      (o) async => throw DioException(
        requestOptions: o,
        type: DioExceptionType.connectionError,
      ),
    );
    await expectLater(
      api.get('/a'),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', 'OFFLINE')),
    );
    expect(store.current, isNotNull);
  });

  test('a rejected refresh token ends the session', () async {
    final api = client((_) async => _error('REFRESH_TOKEN_REUSED'));
    await expectLater(api.get('/a'), throwsA(isA<ApiException>()));
    expect(store.current, isNull);
  });

  test('a saved session is restored without a connection', () async {
    final restored = await SessionStore(const FlutterSecureStorage()).restore();
    expect(restored!.user.email, 's@x.y');
    expect(restored.refreshToken, 'r1');
  });
}
