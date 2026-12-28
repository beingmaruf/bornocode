import 'dart:math';

/// 4s, 8s, 16s ... up to 5 minutes, with jitter so that many phones coming
/// back online do not all call the server at once.
Duration retryDelay(int failures) {
  final seconds = min(300, 2 << min(failures, 8));
  return Duration(
    milliseconds: (seconds * 1000 * (0.75 + Random().nextDouble() / 2)).round(),
  );
}
