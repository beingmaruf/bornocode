import 'dart:async';

import 'package:bornocode_task/core/network/api_client.dart';
import 'package:bornocode_task/core/network/api_exception.dart';
import 'package:bornocode_task/core/session/session.dart';
import 'package:bornocode_task/core/session/session_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AuthRepository {
  AuthRepository(this._api, this._store);

  final ApiClient _api;
  final SessionStore _store;

  Future<void> login({required String email, required String password}) =>
      _authenticate('/auth/login', {'email': email, 'password': password});

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) => _authenticate('/auth/register', {
    'name': name,
    'email': email,
    'password': password,
  });

  Future<void> _authenticate(String path, Map<String, dynamic> body) async {
    final data = await _api.post(path, data: body) as Map<String, dynamic>;
    final session = Session.fromJson(data);
    if (!session.user.isStudent) {
      throw const ApiException(
        code: 'STUDENT_ONLY',
        message: 'This app is for students. Please use a student account.',
      );
    }
    await _store.save(session);
  }

  /// Logs out on this device even when the server cannot be reached.
  Future<void> logout() async {
    try {
      await _api.post('/auth/logout').timeout(const Duration(seconds: 3));
    } on ApiException {
      // The local session is removed either way.
    } on TimeoutException {
      // Same.
    }
    await _store.clear();
  }
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(
    ref.watch(apiClientProvider),
    ref.watch(sessionStoreProvider),
  ),
);
