import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';

class LoggerInterceptor extends Interceptor {
  final Logger logger;

  LoggerInterceptor(this.logger);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    logger.i('''
URL --> ${options.uri}
METHOD --> ${options.method}
HEADERS --> ${_maskedHeaders(options.headers)}
QUERY PARAMETERS --> ${options.queryParameters}
BODY --> ${options.data}
''');
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    logger.i('''
URL --> ${response.realUri}
STATUS CODE --> ${response.statusCode}
HEADERS --> ${_maskedHeaders(response.requestOptions.headers)}
BODY --> ${_formatBody(response.data)}
''');
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    logger.e('''
URL --> ${err.requestOptions.uri}
STATUS CODE --> ${err.response?.statusCode}
HEADERS --> ${_maskedHeaders(err.requestOptions.headers)}
ERROR TYPE --> ${err.type}
ERROR MESSAGE --> ${err.message}
BODY --> ${err.response?.data}
''');
    handler.next(err);
  }

  String _formatBody(dynamic body) {
    if (body == null) return 'null';

    try {
      return const JsonEncoder.withIndent('  ').convert(body);
    } catch (_) {
      return body.toString();
    }
  }

  Map<String, dynamic> _maskedHeaders(Map<String, dynamic> headers) {
    // Debug logs show the full access token, for copying into API tools.
    // Anything else masks it.
    if (kDebugMode) return headers;

    final safeHeaders = Map<String, dynamic>.from(headers);

    for (final key in safeHeaders.keys.toList()) {
      if (key.toLowerCase() == 'authorization') {
        safeHeaders[key] = 'Bearer ***';
      }
    }

    return safeHeaders;
  }
}
