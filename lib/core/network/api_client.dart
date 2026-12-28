import 'package:bornocode_task/core/config/app_config.dart';
import 'package:bornocode_task/core/network/api_exception.dart';
import 'package:bornocode_task/core/network/auth_interceptor.dart';
import 'package:bornocode_task/core/network/logger_interceptor.dart';
import 'package:bornocode_task/core/session/session_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/logger.dart';

/// Thin wrapper over Dio: returns the `data` part and throws [ApiException].
class ApiClient {
  ApiClient(this.dio);

  factory ApiClient.create(SessionStore store) {
    final dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: const Duration(seconds: 10),
        sendTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 20),
      ),
    );
    dio.interceptors.add(AuthInterceptor(dio: dio, store: store));
    // After the auth interceptor, so that the token it adds is logged too.
    if (kDebugMode) {
      dio.interceptors.add(
        LoggerInterceptor(Logger(printer: PrettyPrinter(methodCount: 0))),
      );
    }
    return ApiClient(dio);
  }

  final Dio dio;

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _send('GET', path, query: query);

  Future<dynamic> post(String path, {Object? data}) =>
      _send('POST', path, data: data);

  Future<dynamic> put(String path, {Object? data}) =>
      _send('PUT', path, data: data);

  Future<dynamic> _send(
    String method,
    String path, {
    Object? data,
    Map<String, dynamic>? query,
  }) async {
    try {
      final response = await dio.request<dynamic>(
        path,
        data: data,
        queryParameters: query,
        options: Options(method: method),
      );
      final body = response.data;
      return body is Map ? body['data'] : null;
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}

final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient.create(ref.watch(sessionStoreProvider));
  ref.onDispose(client.dio.close);
  return client;
});
