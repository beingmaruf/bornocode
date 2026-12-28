import 'package:bornocode_task/core/sync/sync_engine.dart';
import 'package:bornocode_task/features/auth/presentation/auth_state.dart';
import 'package:bornocode_task/features/courses/data/course_repository.dart';
import 'package:bornocode_task/features/courses/presentation/my_course_tile.dart';
import 'package:bornocode_task/features/home/presentation/continue_card.dart';
import 'package:bornocode_task/shared/empty_or_first_sync.dart';
import 'package:bornocode_task/shared/message_view.dart';
import 'package:bornocode_task/shared/sync_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
                    if (current != null) ContinueCard(item: current),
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
