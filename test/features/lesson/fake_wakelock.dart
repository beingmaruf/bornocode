import 'package:wakelock_plus_platform_interface/wakelock_plus_platform_interface.dart';

/// Remembers whether the screen is kept on.
class FakeWakelock extends WakelockPlusPlatformInterface {
  bool isOn = false;

  @override
  Future<void> toggle({required bool enable}) async => isOn = enable;

  @override
  Future<bool> get enabled async => isOn;
}
