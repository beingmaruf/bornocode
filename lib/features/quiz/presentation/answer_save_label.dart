import 'package:bornocode_task/features/quiz/domain/answer_save_state.dart';
import 'package:flutter/material.dart';

class AnswerSaveLabel extends StatelessWidget {
  const AnswerSaveLabel({required this.state, super.key});

  final AnswerSaveState state;

  @override
  Widget build(BuildContext context) {
    final (icon, text) = switch (state) {
      AnswerSaveState.saved => (Icons.cloud_done_outlined, 'Saved'),
      AnswerSaveState.saving => (Icons.cloud_upload_outlined, 'Saving'),
      AnswerSaveState.onPhoneOnly => (Icons.cloud_off_outlined, 'On phone'),
    };
    return Row(
      children: [
        Icon(icon, size: 18),
        const SizedBox(width: 6),
        Text(text, style: Theme.of(context).textTheme.labelMedium),
      ],
    );
  }
}
