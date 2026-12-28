import 'dart:async';
import 'dart:convert';

import 'package:bornocode_task/core/sync/retry_delay.dart';
import 'package:web_socket_channel/io.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// Tells the app when something changed on the server. It carries no data: the
/// changes themselves always come through sync, so a lost connection here only
/// means hearing about them later.
class SyncSocket {
  SyncSocket({
    required this._url,
    required this._token,
    required this._onConnected,
    required this._onChanged,
    required this._onRefused,
    this._retryDelay = retryDelay,
  });

  final Uri _url;
  final String? Function() _token;

  /// Something may have changed while there was no connection.
  final void Function() _onConnected;

  /// Called with the kind of record that changed, such as "note".
  final void Function(String entity) _onChanged;

  /// The token has expired or the session has ended. Has to renew the token.
  final Future<void> Function() _onRefused;
  final Duration Function(int failures) _retryDelay;

  WebSocketChannel? _channel;
  Timer? _retry;
  bool _isWanted = false;
  int _failures = 0;

  /// Connects now, also when it was waiting to try again.
  void open() {
    _isWanted = true;
    _retry?.cancel();
    final token = _token();
    if (_channel != null || token == null) return;
    final channel = _channel = IOWebSocketChannel.connect(
      _url,
      headers: {'Authorization': 'Bearer $token'},
      // Notices a connection that died silently, as after leaving the Wi-Fi.
      pingInterval: const Duration(seconds: 30),
      connectTimeout: const Duration(seconds: 15),
    );
    // A failed connection also closes the stream, which is handled there.
    channel.ready.ignore();
    channel.stream.listen(
      _onMessage,
      onError: (_) {},
      onDone: () => _onClosed(channel),
    );
  }

  void close() {
    _isWanted = false;
    _retry?.cancel();
    _failures = 0;
    final channel = _channel;
    _channel = null;
    unawaited(channel?.sink.close());
  }

  void _onMessage(dynamic message) {
    final frame = jsonDecode(message as String) as Map<String, dynamic>;
    switch (frame['type']) {
      case 'auth.ok':
        _failures = 0;
        _onConnected();
      case 'sync.changed':
        _onChanged((frame['data'] as Map<String, dynamic>)['entity'] as String);
    }
  }

  Future<void> _onClosed(WebSocketChannel channel) async {
    if (_channel != channel) return;
    _channel = null;
    if (const {4401, 4403}.contains(channel.closeCode)) await _onRefused();
    if (!_isWanted || _channel != null) return;
    _failures++;
    _retry?.cancel();
    _retry = Timer(_retryDelay(_failures), open);
  }
}
