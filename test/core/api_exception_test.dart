import 'package:bornocode_task/core/network/api_exception.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final request = RequestOptions(path: '/x');

  DioException withResponse(int status, Object? data, [Headers? headers]) =>
      DioException(
        requestOptions: request,
        response: Response(
          requestOptions: request,
          statusCode: status,
          data: data,
          headers: headers,
        ),
      );

  test('no connection is reported as offline and retryable', () {
    final e = ApiException.fromDio(
      DioException(
        requestOptions: request,
        type: DioExceptionType.connectionError,
      ),
    );
    expect(e.code, ApiException.offline);
    expect(e.isRetryable, isTrue);
  });

  test('validation errors are mapped to their fields and not retried', () {
    final e = ApiException.fromDio(
      withResponse(422, {
        'success': false,
        'error': {
          'code': 'VALIDATION_ERROR',
          'message': 'Check the form',
          'details': [
            {'field': 'email', 'message': 'Invalid email'},
          ],
        },
      }),
    );
    expect(e.code, 'VALIDATION_ERROR');
    expect(e.fieldErrors, {'email': 'Invalid email'});
    expect(e.isRetryable, isFalse);
  });

  test('rate limiting exposes Retry-After', () {
    final e = ApiException.fromDio(
      withResponse(
        429,
        {
          'error': {'code': 'RATE_LIMITED', 'message': 'Slow down'},
        },
        Headers.fromMap({
          'retry-after': ['7'],
        }),
      ),
    );
    expect(e.retryAfter, const Duration(seconds: 7));
    expect(e.isRetryable, isTrue);
  });

  test('an error page that is not from the API is tried again', () {
    final e = ApiException.fromDio(withResponse(403, '<html>Blocked'));
    expect(e.isRetryable, isTrue);
  });

  test('a server that is down for a moment is tried again', () {
    for (final status in [500, 502, 503, 504]) {
      final e = ApiException.fromDio(
        withResponse(status, {
          'error': {'code': 'UNAVAILABLE', 'message': 'Try later'},
        }),
      );
      expect(e.isRetryable, isTrue, reason: '$status');
    }
  });

  test('a non-JSON server error does not crash', () {
    final e = ApiException.fromDio(withResponse(502, '<html>Bad gateway'));
    expect(e.code, ApiException.unknown);
    expect(e.isRetryable, isTrue);
  });
}
