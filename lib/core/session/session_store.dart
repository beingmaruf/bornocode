import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../features/auth/domain/app_user.dart';

class Session {
  const Session({
    required this.user,
    required this.accessToken,
    required this.refreshToken,
  });

  factory Session.fromJson(Map<String, dynamic> json) => Session(
    user: AppUser.fromJson(json['user'] as Map<String, dynamic>),
    accessToken: json['accessToken'] as String,
    refreshToken: json['refreshToken'] as String,
  );

  final AppUser user;
  final String accessToken;
  final String refreshToken;

  Map<String, dynamic> toJson() => {
    'user': user.toJson(),
    'accessToken': accessToken,
    'refreshToken': refreshToken,
  };
}

/// Holds the logged-in session in memory and in the device's secure storage.
///
/// The user and both tokens are one value, so they can never be half-saved.
class SessionStore {
  SessionStore(this._storage);

  static const _key = 'session';

  final FlutterSecureStorage _storage;
  final _changes = StreamController<Session?>.broadcast();
  Session? _current;

  Session? get current => _current;
  Stream<Session?> get changes => _changes.stream;

  Future<Session?> restore() async {
    try {
      final raw = await _storage.read(key: _key);
      if (raw != null) {
        _current = Session.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      }
    } catch (_) {
      // Unreadable storage must not lock the student out: ask them to log in.
      _current = null;
    }
    return _current;
  }

  Future<void> save(Session session) async {
    _current = session;
    await _storage.write(key: _key, value: jsonEncode(session.toJson()));
    _changes.add(session);
  }

  Future<void> clear() async {
    _current = null;
    _changes.add(null);
    await _storage.delete(key: _key);
  }

  void dispose() => _changes.close();
}

final sessionStoreProvider = Provider<SessionStore>((ref) {
  final store = SessionStore(const FlutterSecureStorage());
  ref.onDispose(store.dispose);
  return store;
});
