import 'package:bornocode_task/features/quiz/domain/quiz_question.dart';
import 'package:flutter/material.dart';

/// A question to answer, or to review when [onChoose] is null.
class QuestionCard extends StatelessWidget {
  const QuestionCard({
    required this.number,
    required this.question,
    required this.selected,
    this.onChoose,
    super.key,
  });

  final int number;
  final QuizQuestion question;
  final Set<int> selected;
  final void Function(int option)? onChoose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final correct = question.correct;
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$number. ${question.text}', style: theme.textTheme.titleMedium),
          if (question.isMultiple)
            Text('Choose all that apply', style: theme.textTheme.bodySmall),
          const SizedBox(height: 8),
          for (final (i, option) in question.options.indexed)
            Semantics(
              selected: selected.contains(i),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  selected: selected.contains(i),
                  selectedTileColor: theme.colorScheme.secondaryContainer,
                  selectedColor: theme.colorScheme.onSecondaryContainer,
                  leading: Icon(
                    question.isMultiple
                        ? selected.contains(i)
                              ? Icons.check_box
                              : Icons.check_box_outline_blank
                        : selected.contains(i)
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                  ),
                  title: Text(option),
                  trailing: correct == null
                      ? null
                      : correct.contains(i)
                      ? const Icon(Icons.check, semanticLabel: 'Correct answer')
                      : selected.contains(i)
                      ? Icon(
                          Icons.close,
                          color: theme.colorScheme.error,
                          semanticLabel: 'Wrong',
                        )
                      : null,
                  onTap: onChoose == null ? null : () => onChoose!(i),
                ),
              ),
            ),
          if (question.explanation?.isNotEmpty ?? false)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: Text(question.explanation!),
            ),
        ],
      ),
    );
  }
}
