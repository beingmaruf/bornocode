import 'package:bornocode_task/features/lesson/domain/device_level.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:volume_controller/volume_controller.dart';

/// Brightness and volume of the phone, both from 0 to 1. The brightness is
/// changed only inside this app.
class DeviceLevels {
  Future<double> read(DeviceLevel level) => switch (level) {
    DeviceLevel.brightness => ScreenBrightness.instance.application,
    DeviceLevel.volume => VolumeController.instance.getVolume(),
  };

  Future<void> write(DeviceLevel level, double value) async {
    switch (level) {
      case DeviceLevel.brightness:
        await ScreenBrightness.instance.setApplicationScreenBrightness(value);
      case DeviceLevel.volume:
        // The player shows the new volume itself.
        VolumeController.instance.showSystemUI = false;
        await VolumeController.instance.setVolume(value);
    }
  }

  Future<void> resetBrightness() =>
      ScreenBrightness.instance.resetApplicationScreenBrightness();
}

final deviceLevelsProvider = Provider((ref) => DeviceLevels());
