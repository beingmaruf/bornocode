import 'package:bornocode_task/core/database/app_database.dart';
import 'package:bornocode_task/core/sync/sync_store.dart';
import 'package:bornocode_task/features/lesson/data/note_repository.dart';
import 'package:bornocode_task/features/lesson/presentation/note_editor.dart';
import 'package:bornocode_task/shared/format.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
      builder: (_) => NoteEditor(initial: note?.body ?? '', atSeconds: at),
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
