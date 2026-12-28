import 'dart:async';
import 'dart:io';

import 'package:bornocode_task/core/network/api_exception.dart';
import 'package:bornocode_task/features/lesson/domain/playback_source.dart';
import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

typedef SaveProgress = Future<void> Function(
  int positionSeconds, {
  required bool completed,
});

/// Where to start: at the saved position, or from the beginning when the
/// lesson was already watched to the end.
Duration resumePoint(int savedSeconds, Duration length) {
  final saved = Duration(seconds: savedSeconds);
  return saved >= length - const Duration(seconds: 3) ? Duration.zero : saved;
}

/// Students rarely watch the closing seconds of a class, so 95% counts as done.
bool isWatched(Duration position, Duration length) =>
    length > Duration.zero && position >= length * 0.95;

/// Plays one video or audio lesson and keeps its progress saved on the phone:
/// every 10 seconds, on pause, when leaving, and at the end.
class LessonPlayback extends ChangeNotifier {
  LessonPlayback({
    required this._loadSources,
    required this._save,
    required int startAtSeconds,
  }) : _position = startAtSeconds;

  static const saveEvery = 10;

  /// A long video starts with an index of about 1 MB, which takes a minute on
  /// a very slow connection. A lost connection fails earlier by itself.
  static const _startLimit = Duration(minutes: 2);
  static const _doubleTap = Duration(milliseconds: 300);
  static const _slowAfter = Duration(seconds: 8);

  final Future<List<PlaybackSource>> Function() _loadSources;
  final SaveProgress _save;

  VideoPlayerController? _player;
  int _position;
  int? _dragSeconds;
  int _lastSaved = -1;
  bool _finished = false;
  bool _wasPlaying = false;
  bool _wasActive = false;
  bool _wantsToPlay = false;
  bool _isHeld = false;
  bool _isMuted = false;
  DateTime? _toggledAt;
  bool _disposed = false;
  bool _isSlowToStart = false;
  Timer? _slowTimer;
  String? _error;

  /// Null until the media is ready.
  VideoPlayerController? get player => _player;
  String? get error => _error;

  /// How far the lesson can play without the internet. Shown on the seek bar.
  int get loadedSeconds {
    final player = _player;
    if (player == null) return 0;
    final value = player.value;
    if (player.dataSourceType == DataSourceType.file) {
      return value.duration.inSeconds;
    }
    for (final range in value.buffered) {
      if (range.start <= value.position && value.position <= range.end) {
        return range.end.inSeconds;
      }
    }
    return _position;
  }

  /// Still loading, but long enough that the student should be told why.
  bool get isSlowToStart => _isSlowToStart;
  int get positionSeconds => _position;

  /// Where the seek bar stands: under the finger while it is dragged.
  int get shownSeconds => _dragSeconds ?? _position;

  bool get isMuted => _isMuted;

  /// Nothing to show yet at the current place.
  bool get isLoading {
    final value = _player?.value;
    return value != null && value.isBuffering && !value.isCompleted;
  }

  /// Stopped only because the next part has not arrived yet.
  bool get isWaiting {
    final value = _player?.value;
    return value != null &&
        value.isBuffering &&
        !value.isPlaying &&
        !value.isCompleted &&
        _wantsToPlay;
  }

  /// Playing, or about to go on by itself when more data arrives. The player
  /// reports a slow connection as "not playing", which is not a pause.
  bool get isActive => (_player?.value.isPlaying ?? false) || isWaiting;

  /// Also used to try again: continues from the last known position.
  Future<void> load({bool autoplay = false}) async {
    _error = null;
    _dragSeconds = null;
    _wantsToPlay = autoplay;
    final old = _player;
    _player = null;
    _stopSlowTimer();
    _slowTimer = Timer(_slowAfter, () {
      _isSlowToStart = true;
      notifyListeners();
    });
    notifyListeners();
    old?.removeListener(_onTick);
    await old?.dispose();

    try {
      Object? failure;
      for (final source in await _loadSources()) {
        if (_disposed) return;
        final player = source.uri.isScheme('file')
            ? VideoPlayerController.file(File.fromUri(source.uri))
            : VideoPlayerController.networkUrl(
                source.uri,
                formatHint: source.isHls ? VideoFormat.hls : null,
              );
        try {
          await player.initialize().timeout(_startLimit);
          await player.seekTo(resumePoint(_position, player.value.duration));
        } catch (e) {
          failure = e;
          await player.dispose();
          continue;
        }
        if (_disposed) {
          await player.dispose();
          return;
        }
        _stopSlowTimer();
        _player = player..addListener(_onTick);
        if (_isMuted) await player.setVolume(0);
        if (_wantsToPlay && !_isHeld) await player.play();
        notifyListeners();
        return;
      }
      throw failure ?? StateError('No playable source');
    } on ApiException catch (e) {
      _fail(e.message);
    } catch (e) {
      debugPrint('Playback failed: $e');
      _fail('This lesson could not be played. Check your connection.');
    }
  }

  void _stopSlowTimer() {
    _slowTimer?.cancel();
    _isSlowToStart = false;
  }

  void _fail(String message) {
    if (_disposed) return;
    _stopSlowTimer();
    _error = message;
    notifyListeners();
  }

  void _onTick() {
    final value = _player!.value;
    if (value.hasError) {
      _player!.removeListener(_onTick);
      _saveNow();
      unawaited(WakelockPlus.disable());
      _wasPlaying = false;
      _wasActive = false;
      _fail('The connection was lost. Your place is saved.');
      return;
    }
    _position = value.position.inSeconds;
    if (value.isCompleted) _wantsToPlay = false;
    if (value.isPlaying != _wasPlaying) {
      _wasPlaying = value.isPlaying;
      if (!value.isPlaying) _saveNow();
    }
    if (isActive != _wasActive) {
      _wasActive = isActive;
      unawaited(WakelockPlus.toggle(enable: isActive));
    }
    final watched =
        value.isCompleted || isWatched(value.position, value.duration);
    if (watched && !_finished) {
      _finished = true;
      _lastSaved = _position;
      unawaited(_save(_position, completed: true));
    } else if (value.isPlaying && (_position - _lastSaved).abs() >= saveEvery) {
      _saveNow();
    }
    notifyListeners();
  }

  void _saveNow() {
    if (_position == _lastSaved || _position == 0) return;
    _lastSaved = _position;
    unawaited(_save(_position, completed: false));
  }

  /// Keeps the video still while something is explained on top of it. It goes
  /// on loading.
  Future<void> hold() {
    _isHeld = true;
    return pause();
  }

  /// Plays now, or as soon as the video has loaded.
  Future<void> start() async {
    _isHeld = false;
    _wantsToPlay = true;
    await _player?.play();
  }

  Future<void> toggle() async {
    final player = _player;
    if (player == null) return;
    // A double tap on the button means the same as a single one.
    final now = DateTime.now();
    final last = _toggledAt;
    if (last != null && now.difference(last) < _doubleTap) return;
    _toggledAt = now;
    if (isActive) return pause();
    if (player.value.isCompleted) await player.seekTo(Duration.zero);
    await start();
  }

  Future<void> pause() async {
    _wantsToPlay = false;
    await _player?.pause();
    // While waiting, the player itself sees no change and stays silent.
    if (!_disposed && _player != null && _error == null) _onTick();
  }

  /// Moves only the seek bar. The video jumps once, when the finger is lifted,
  /// so that no data is spent on the places passed on the way.
  void dragTo(int seconds) {
    _dragSeconds = seconds;
    notifyListeners();
  }

  /// Several skips in a row add up, also before the video has caught up.
  Future<void> skip(int seconds) => seek(shownSeconds + seconds);

  Future<void> setMuted(bool value) async {
    _isMuted = value;
    notifyListeners();
    await _player?.setVolume(value ? 0 : 1);
  }

  Future<void> seek(int seconds) async {
    final player = _player;
    if (player == null) return;
    final target = seconds.clamp(0, player.value.duration.inSeconds);
    dragTo(target);
    await player.seekTo(Duration(seconds: target));
    // A later jump may already be on its way.
    if (_disposed || _dragSeconds != target) return;
    _dragSeconds = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _stopSlowTimer();
    _player?.removeListener(_onTick);
    _saveNow();
    unawaited(WakelockPlus.disable());
    unawaited(_player?.dispose());
    super.dispose();
  }
}
