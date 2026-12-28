import 'package:bornocode_task/core/sync/sync_engine.dart';
import 'package:bornocode_task/features/courses/data/course_repository.dart';
import 'package:bornocode_task/features/courses/presentation/catalog_filter_notifier.dart';
import 'package:bornocode_task/features/courses/presentation/catalog_tile.dart';
import 'package:bornocode_task/shared/empty_or_first_sync.dart';
import 'package:bornocode_task/shared/message_view.dart';
import 'package:bornocode_task/shared/sync_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ExploreScreen extends ConsumerWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(catalogFilterProvider);
    final notifier = ref.read(catalogFilterProvider.notifier);
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final courses = ref.watch(catalogProvider).value;
    return Scaffold(
      appBar: AppBar(title: const Text('Explore')),
      body: Column(
        children: [
          const SyncBanner(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: ref.watch(searchControllerProvider),
              onChanged: notifier.setSearch,
              // Otherwise the keyboard returns when coming back from a course.
              onTapOutside: (_) => FocusScope.of(context).unfocus(),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search courses or teachers',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: filter.search.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close),
                        onPressed: notifier.clearSearch,
                      ),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              spacing: 8,
              children: [
                FilterChip(
                  label: const Text('Saved'),
                  selected: filter.savedOnly,
                  onSelected: notifier.setSavedOnly,
                ),
                for (final c in categories)
                  FilterChip(
                    label: Text(c),
                    selected: filter.category == c,
                    onSelected: (v) => notifier.setCategory(v ? c : null),
                  ),
              ],
            ),
          ),
          Expanded(
            child: switch (courses) {
              null => const Center(child: CircularProgressIndicator()),
              [] => EmptyOrFirstSync(
                empty: MessageView(
                  icon: Icons.search_off,
                  title: filter.isActive
                      ? 'No matching courses'
                      : 'No courses available',
                  actionLabel: filter.isActive ? 'Clear filters' : null,
                  onAction: notifier.clearAll,
                ),
              ),
              _ => RefreshIndicator(
                onRefresh: ref.read(syncEngineProvider).sync,
                child: ListView.builder(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: courses.length,
                  itemBuilder: (_, i) => CatalogTile(course: courses[i]),
                ),
              ),
            },
          ),
        ],
      ),
    );
  }
}
