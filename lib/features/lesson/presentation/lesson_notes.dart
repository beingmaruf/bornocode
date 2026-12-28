import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/sync/sync_store.dart';
import '../../../shared/format.dart';
import '../data/note_repository.dart';

/// The student's notes for a lesson. Work offline, like progress.
class LessonNotes extends ConsumerWidget {
  const LessonNotes({
    required this.lessonId,
    required this.currentSecond,
    required this.onOpenAt,
    super.key,
  });

  final String lessonId;

  /// Position to attach to a new note; null for lessons that are read.
  final int? Function() currentSecond;
  final void Function(int seconds) onOpenAt;

  Future<void> _edit(BuildContext context, WidgetRef ref, [Note? note]) async {
    final at = note == null ? currentSecond() : note.atSeconds;
    final store = ref.read(syncStoreProvider);
    final body = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _NoteEditor(initial: note?.body ?? '', atSeconds: at),
    );
    if (body == null || body == note?.body) return;
    await store.saveNote(
      id: note?.id,
      lessonId: lessonId,
      body: body,
      atSeconds: at,
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Note note) async {
    final store = ref.read(syncStoreProvider);
    final messenger = ScaffoldMessenger.of(context);
    await store.deleteNote(note.id);
    messenger.showSnackBar(
      SnackBar(
        content: const Text('Note deleted'),
        action: SnackBarAction(
          label: 'Undo',
          // A new note: the server refuses edits to a deleted one.
          onPressed: () => store.saveNote(
            lessonId: note.lessonId,
            body: note.body,
            atSeconds: note.atSeconds,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notes = ref.watch(lessonNotesProvider(lessonId)).value ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'My notes',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              TextButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Add note'),
                onPressed: () => _edit(context, ref),
              ),
            ],
          ),
        ),
        for (final note in notes)
          ListTile(
            leading: note.atSeconds == null
                ? const Icon(Icons.notes)
                : ActionChip(
                    label: Text(formatDuration(note.atSeconds!)),
                    tooltip: 'Go to this moment',
                    onPressed: () => onOpenAt(note.atSeconds!),
                  ),
            title: Text(note.body),
            onTap: () => _edit(context, ref, note),
            trailing: IconButton(
              tooltip: 'Delete note',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _delete(context, ref, note),
            ),
          ),
      ],
    );
  }
}

class _NoteEditor extends StatefulWidget {
  const _NoteEditor({required this.initial, required this.atSeconds});

  final String initial;
  final int? atSeconds;

  @override
  State<_NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends State<_NoteEditor> {
  late final _text = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final at = widget.atSeconds;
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
          TextField(
            controller: _text,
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
          ValueListenableBuilder(
            valueListenable: _text,
            builder: (context, value, _) => FilledButton(
              onPressed: value.text.trim().isEmpty
                  ? null
                  : () => Navigator.pop(context, value.text.trim()),
              child: const Text('Save note'),
            ),
          ),
        ],
      ),
    );
  }
}
