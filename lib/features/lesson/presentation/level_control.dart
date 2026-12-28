import 'dart:async';

import 'package:bornocode_task/features/lesson/data/device_levels.dart';
import 'package:bornocode_task/features/lesson/domain/device_level.dart';
import 'package:bornocode_task/features/lesson/presentation/player_hint.dart';
import 'package:bornocode_task/features/lesson/presentation/player_hint_notifier.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Turns a slide of the finger into brightness or volume.
class LevelControl {
  LevelControl(this._levels, this._hints);

  final DeviceLevels _levels;
  final PlayerHintNotifier _hints;

  DeviceLevel? _level;
  double? _value;
  bool _brightnessChanged = false;

  /// Whether the current slide belongs to a level, and not to full screen.
  bool get isActive => _level != null;

  Future<void> start(DeviceLevel level) async {
    _level = level;
    _value = null;
    try {
      final value = await _levels.read(level);
      if (_level == level) _value = value;
    } on PlatformException catch (e) {
      debugPrint('Cannot read $level: $e');
    }
  }

  /// [change] is a part of the whole range: 1 goes from nothing to full.
  void slide(double change) {
    final level = _level;
    final old = _value;
    if (level == null || old == null) return;
    final value = (old + change).clamp(0.0, 1.0);
    _value = value;
    if (level == DeviceLevel.brightness) _brightnessChanged = true;
    unawaited(_write(level, value));
    _hints.show(
      PlayerHint(
        icon: switch (level) {
          DeviceLevel.brightness => Icons.brightness_6,
          // Shown as 0%.
          DeviceLevel.volume when value < 0.005 => Icons.volume_off,
          DeviceLevel.volume => Icons.volume_up,
        },
        alignment: const Alignment(0, -0.8),
        level: value,
        text: '${(value * 100).round()}%',
      ),
    );
  }

  void end() => _level = null;

  Future<void> _write(DeviceLevel level, double value) async {
    try {
      await _levels.write(level, value);
    } on PlatformException catch (e) {
      debugPrint('Cannot change $level: $e');
    }
  }

  /// The rest of the app gets the phone's own brightness back.
  void dispose() {
    if (_brightnessChanged) unawaited(_levels.resetBrightness());
  }
}

final levelControlProvider = Provider.autoDispose<LevelControl>((ref) {
  final control = LevelControl(
    ref.watch(deviceLevelsProvider),
    ref.watch(playerHintProvider.notifier),
  );
  ref.onDispose(control.dispose);
  return control;
});
