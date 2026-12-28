import 'package:bornocode_task/core/network/api_exception.dart';
import 'package:bornocode_task/core/session/session.dart';
import 'package:bornocode_task/core/session/session_store.dart';
import 'package:dio/dio.dart';

/// Adds the access token, and renews it once when the server says it expired.
///
/// Refresh tokens are single use, so requests that fail together share one
/// refresh. A refresh that fails for lack of connection keeps the session: only
/// the server can end it.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({required this.dio, required this.store});

  static const _retried = 'authRetried';
  static const _sessionEnded = {
    'TOKEN_MISSING',
    'TOKEN_INVALID',
    'SESSION_REVOKED',
    'REFRESH_TOKEN_INVALID',
    'REFRESH_TOKEN_REUSED',
  };

  final Dio dio;
  final SessionStore store;
  Future<String?>? _refreshing;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = store.current?.accessToken;
    if (token != null && !_isPublic(options)) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final session = store.current;
    if (err.response?.statusCode != 401 ||
        _isPublic(options) ||
        session == null) {
      return handler.next(err);
    }

    final code = ApiException.fromDio(err).code;
    final sentToken = options.headers['Authorization'];
    final isCurrent = sentToken == 'Bearer ${session.accessToken}';
    if (_sessionEnded.contains(code)) {
      // An answer about an older token says nothing about the current session.
      if (isCurrent) await store.clear();
      return handler.next(err);
    }
    if (code != 'TOKEN_EXPIRED' || options.extra[_retried] == true) {
      return handler.next(err);
    }

    try {
      final token = isCurrent
          ? await (_refreshing ??= _refresh(session)
                .whenComplete(() => _refreshing = null))
          : session.accessToken;
      if (token == null) return handler.next(err);
      options.extra[_retried] = true;
      handler.resolve(await dio.fetch<dynamic>(options));
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  Future<String?> _refresh(Session session) async {
    try {
      final response = await dio.post<Map<String, dynamic>>(
        '/auth/refresh',
        data: {'refreshToken': session.refreshToken},
      );
      final data = response.data!['data'] as Map<String, dynamic>;
      // The student may have logged out while this was in flight.
      if (store.current?.refreshToken != session.refreshToken) return null;
      final token = data['accessToken'] as String;
      await store.save(
        Session(
          user: session.user,
          accessToken: token,
          refreshToken: data['refreshToken'] as String,
        ),
      );
      return token;
    } on DioException catch (e) {
      if (_sessionEnded.contains(ApiException.fromDio(e).code) &&
          store.current?.refreshToken == session.refreshToken) {
        await store.clear();
      }
      rethrow;
    }
  }

  bool _isPublic(RequestOptions o) =>
      const {'/auth/login', '/auth/register', '/auth/refresh'}.contains(o.path);
}
