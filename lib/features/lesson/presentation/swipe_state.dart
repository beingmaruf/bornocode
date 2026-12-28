/// How far the video has been pulled by the finger.
class SwipeState {
  const SwipeState({this.offset = 0, this.isDragging = false});

  /// The pull that moves the video as far as it goes.
  static const limit = 160.0;

  /// Negative is up.
  final double offset;
  final bool isDragging;

  /// From 0, in its place, to 1.
  double get progress => offset.abs() / limit;

  /// Follows the finger at once, and goes back smoothly when it is lifted.
  Duration get duration =>
      isDragging ? Duration.zero : const Duration(milliseconds: 250);
}
