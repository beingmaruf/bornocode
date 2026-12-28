import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/sync/sync_controller.dart';
import '../../../shared/message_view.dart';
import '../../../shared/sync_widgets.dart';
import '../../auth/presentation/auth_state.dart';
import '../../courses/data/course_repository.dart';
import '../../courses/presentation/course_widgets.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(currentUserProvider).value?.name;
    final courses = ref.watch(myCoursesProvider).value;
    final current = courses?.where((c) => !c.isFinished).firstOrNull;
    final others = [...?courses?.where((c) => c != current)];
    return Scaffold(
      appBar: AppBar(title: Text(name == null ? 'Home' : 'Hello, $name')),
      body: Column(
        children: [
          const SyncBanner(),
          Expanded(
            child: switch (courses) {
              null => const Center(child: CircularProgressIndicator()),
              [] => EmptyOrFirstSync(
                empty: MessageView(
                  icon: Icons.school_outlined,
                  title: 'Start your first course',
                  body: 'Pick a course and your next lesson will wait here.',
                  actionLabel: 'Explore courses',
                  onAction: () => context.go('/explore'),
                ),
              ),
              _ => RefreshIndicator(
                onRefresh: ref.read(syncEngineProvider).sync,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  children: [
                    if (current != null) _ContinueCard(item: current),
                    if (others.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
                        child: Text(
                          'Your other courses',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      for (final item in others.take(3))
                        MyCourseTile(item: item),
                      if (others.length > 3)
                        TextButton(
                          onPressed: () => context.go('/learning'),
                          child: const Text('See all my courses'),
                        ),
                    ],
                  ],
                ),
              ),
            },
          ),
        ],
      ),
    );
  }
}

/// One tap back to where the student stopped.
class _ContinueCard extends ConsumerWidget {
  const _ContinueCard({required this.item});

  final MyCourse item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final onCard = theme.colorScheme.onPrimaryContainer;
    final lessons =
        ref.watch(courseLessonsProvider(item.course.id)).value ?? const [];
    final next = nextLesson(lessons);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Continue learning',
              style: theme.textTheme.labelLarge?.copyWith(color: onCard),
            ),
            const SizedBox(height: 8),
            Text(
              next?.lesson.title ?? item.course.title,
              style: theme.textTheme.headlineSmall?.copyWith(color: onCard),
            ),
            if (next != null)
              Text(item.course.title, style: TextStyle(color: onCard)),
            const SizedBox(height: 16),
            LinearProgressIndicator(
              value: item.fraction,
              borderRadius: BorderRadius.circular(4),
              backgroundColor: theme.colorScheme.surface,
            ),
            const SizedBox(height: 6),
            Text(
              '${item.completedLessons} of ${item.totalLessons} lessons done',
              style: theme.textTheme.bodySmall?.copyWith(color: onCard),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              icon: const Icon(Icons.play_arrow),
              label: Text(next == null ? 'Open course' : 'Continue'),
              onPressed: () => context.push(
                next == null
                    ? '/course/${item.course.id}'
                    : '/lesson/${next.lesson.id}',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
