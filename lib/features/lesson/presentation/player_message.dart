import 'package:bornocode_task/features/lesson/presentation/lesson_playback.dart';
import 'package:flutter/material.dart';

/// Shown in place of the picture while it loads or when it cannot play.
class PlayerMessage extends StatelessWidget {
  const PlayerMessage({required this.playback, super.key});

  final LessonPlayback playback;

  @override
  Widget build(BuildContext context) {
    final error = playback.error;
    final text =
        error ??
        (playback.isSlowToStart
            ? 'Your connection is slow. Still loading…'
            : null);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            if (error == null) const CircularProgressIndicator(),
            if (text != null) Text(text, textAlign: TextAlign.center),
            if (error != null)
              FilledButton(
                onPressed: () => playback.load(autoplay: true),
                child: const Text('Try again'),
              ),
          ],
        ),
      ),
    );
  }
}
