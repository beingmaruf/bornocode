import 'package:bornocode_task/features/courses/data/course_repository.dart';
import 'package:bornocode_task/features/lesson/presentation/open_lesson_view.dart';
import 'package:bornocode_task/shared/message_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class LessonScreen extends ConsumerWidget {
  const LessonScreen({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(lessonProvider(id));
    final item = state.value;
    if (item == null || item.lesson.isLocked) {
      return Scaffold(
        appBar: AppBar(),
        body: state.isLoading
            ? const Center(child: CircularProgressIndicator())
            : MessageView(
                icon: item == null ? Icons.search_off : Icons.lock_outline,
                title: item == null
                    ? 'This lesson is no longer available'
                    : 'Join the course to open this lesson',
              ),
      );
    }
    return OpenLessonView(item: item);
  }
}
