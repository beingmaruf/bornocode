import 'package:bornocode_task/features/lesson/data/device_levels.dart';
import 'package:bornocode_task/features/lesson/domain/device_level.dart';

class FakeDeviceLevels extends DeviceLevels {
  final values = {DeviceLevel.brightness: 0.5, DeviceLevel.volume: 0.5};
  bool wasReset = false;

  @override
  Future<double> read(DeviceLevel level) async => values[level]!;

  @override
  Future<void> write(DeviceLevel level, double value) async =>
      values[level] = value;

  @override
  Future<void> resetBrightness() async => wasReset = true;
}
