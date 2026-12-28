import 'package:bornocode_task/core/sync/sync_engine.dart';
import 'package:bornocode_task/features/courses/data/course_repository.dart';
import 'package:bornocode_task/features/courses/presentation/my_course_tile.dart';
import 'package:bornocode_task/shared/empty_or_first_sync.dart';
import 'package:bornocode_task/shared/message_view.dart';
import 'package:bornocode_task/shared/sync_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class MyLearningScreen extends ConsumerWidget {
  const MyLearningScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final courses = ref.watch(myCoursesProvider).value;
    return Scaffold(
      appBar: AppBar(title: const Text('My Learning')),
      body: Column(
        children: [
          const SyncBanner(),
          Expanded(
            child: switch (courses) {
              null => const Center(child: CircularProgressIndicator()),
              [] => EmptyOrFirstSync(
                empty: MessageView(
                  icon: Icons.play_lesson_outlined,
                  title: 'You have no courses yet',
                  body: 'Courses you join or buy appear here.',
                  actionLabel: 'Explore courses',
                  onAction: () => context.go('/explore'),
                ),
              ),
              _ => RefreshIndicator(
                onRefresh: ref.read(syncEngineProvider).sync,
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: courses.length,
                  itemBuilder: (_, i) => MyCourseTile(item: courses[i]),
                ),
              ),
            },
          ),
        ],
      ),
    );
  }
}
