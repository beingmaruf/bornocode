import 'package:bornocode_task/features/lesson/presentation/player_hint_notifier.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PlayerHintView extends ConsumerWidget {
  const PlayerHintView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hint = ref.watch(playerHintProvider);
    if (hint == null) return const SizedBox.shrink();
    return IgnorePointer(
      child: Align(
        alignment: hint.alignment,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.black87,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: [
              Icon(hint.icon, color: Colors.white),
              if (hint.level case final level?)
                SizedBox(
                  width: 96,
                  child: LinearProgressIndicator(
                    value: level,
                    color: Colors.white,
                    backgroundColor: Colors.white24,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              if (hint.text case final text?) Text(text),
            ],
          ),
        ),
      ),
    );
  }
}
