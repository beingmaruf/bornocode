import 'package:flutter/material.dart';

/// Shows or hides its child a moment later, so that a very short wait does not
/// make the player flicker.
class DelayedFade extends StatelessWidget {
  const DelayedFade({required this.isVisible, required this.child, super.key});

  final bool isVisible;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: isVisible ? 1 : 0),
      duration: const Duration(milliseconds: 400),
      curve: const Interval(0.6, 1),
      builder: (context, opacity, child) => IgnorePointer(
        ignoring: opacity == 0,
        child: Opacity(opacity: opacity, child: child),
      ),
      child: child,
    );
  }
}
