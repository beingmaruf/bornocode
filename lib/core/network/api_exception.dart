import 'package:dio/dio.dart';

/// The single error type the rest of the app sees for a failed request.
class ApiException implements Exception {
  const ApiException({
    required this.code,
    required this.message,
    this.statusCode,
    this.fieldErrors = const {},
    this.retryAfter,
  });

  static const offline = 'OFFLINE';
  static const timeout = 'TIMEOUT';
  static const unknown = 'UNKNOWN';

  factory ApiException.fromDio(DioException e) {
    final response = e.response;
    if (response == null) {
      return switch (e.type) {
        DioExceptionType.connectionError => const ApiException(
          code: offline,
          message: 'No internet connection.',
        ),
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout => const ApiException(
          code: timeout,
          message: 'The connection is too slow. Please try again.',
        ),
        _ => const ApiException(
          code: unknown,
          message: 'Something went wrong. Please try again.',
        ),
      };
    }

    final body = response.data;
    final error = body is Map ? body['error'] : null;
    final details = error is Map ? error['details'] : null;
    final seconds = int.tryParse(response.headers.value('retry-after') ?? '');
    return ApiException(
      code: error is Map ? '${error['code'] ?? unknown}' : unknown,
      message: error is Map && error['message'] is String
          ? error['message'] as String
          : 'Something went wrong. Please try again.',
      statusCode: response.statusCode,
      fieldErrors: {
        if (details is List)
          for (final d in details)
            if (d is Map && d['field'] != null)
              '${d['field']}': '${d['message'] ?? 'Invalid value'}',
      },
      retryAfter: seconds == null ? null : Duration(seconds: seconds),
    );
  }

  final String code;
  final String message;
  final int? statusCode;
  final Map<String, String> fieldErrors;
  final Duration? retryAfter;

  /// Whether the same request may succeed later without being changed.
  bool get isRetryable =>
      code == offline ||
      code == timeout ||
      // Not an answer from our API, for example from a proxy or a Wi-Fi login.
      code == unknown ||
      statusCode == 429 ||
      statusCode == 500 ||
      statusCode == 502 ||
      statusCode == 503 ||
      statusCode == 504;

  @override
  String toString() => 'ApiException($code, $statusCode): $message';
}
