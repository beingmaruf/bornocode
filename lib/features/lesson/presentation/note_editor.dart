import 'package:bornocode_task/features/lesson/presentation/note_draft_notifier.dart';
import 'package:bornocode_task/shared/format.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Bottom sheet for writing a note. Closes with the text when saved.
class NoteEditor extends ConsumerWidget {
  const NoteEditor({required this.initial, required this.atSeconds, super.key});

  final String initial;
  final int? atSeconds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final at = atSeconds;
    final draft = ref.watch(noteDraftProvider(initial)).trim();
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            initialValue: initial,
            onChanged: ref.read(noteDraftProvider(initial).notifier).update,
            autofocus: true,
            minLines: 3,
            maxLines: 8,
            maxLength: 10000,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: at == null ? 'Note' : 'Note at ${formatDuration(at)}',
            ),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: draft.isEmpty
                ? null
                : () => Navigator.pop(context, draft),
            child: const Text('Save note'),
          ),
        ],
      ),
    );
  }
}
