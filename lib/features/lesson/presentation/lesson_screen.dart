import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/sync/sync_store.dart';
import '../../../shared/message_view.dart';
import '../../courses/data/course_repository.dart';

class LessonScreen extends ConsumerWidget {
  const LessonScreen({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(lessonProvider(id));
    final item = state.value;
    if (item == null) {
      return Scaffold(
        appBar: AppBar(),
        body: state.isLoading
            ? const Center(child: CircularProgressIndicator())
            : const MessageView(
                icon: Icons.search_off,
                title: 'This lesson is no longer available',
              ),
      );
    }
    final lesson = item.lesson;
    return Scaffold(
      appBar: AppBar(title: Text(lesson.title)),
      body: lesson.type == 'article'
          ? SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: SelectableText(
                lesson.content ?? '',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            )
          : const MessageView(
              icon: Icons.play_circle_outline,
              title: 'The player is not ready yet',
            ),
      bottomNavigationBar: lesson.type != 'article'
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton(
                  onPressed: item.isCompleted
                      ? null
                      : () => ref
                            .read(syncStoreProvider)
                            .saveProgress(
                              id,
                              positionSeconds: 0,
                              completed: true,
                            ),
                  child: Text(item.isCompleted ? 'Done' : 'Mark as done'),
                ),
              ),
            ),
    );
  }
}
