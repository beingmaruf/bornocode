import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/sync/sync_controller.dart';
import '../../../shared/message_view.dart';
import '../../../shared/sync_widgets.dart';
import '../data/course_repository.dart';
import 'course_widgets.dart';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  final _search = TextEditingController();
  String? _category;
  bool _savedOnly = false;

  bool get _isFiltered =>
      _search.text.trim().isNotEmpty || _category != null || _savedOnly;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final courses = ref
        .watch(
          catalogProvider((
            search: _search.text,
            category: _category,
            savedOnly: _savedOnly,
          )),
        )
        .value;
    return Scaffold(
      appBar: AppBar(title: const Text('Explore')),
      body: Column(
        children: [
          const SyncBanner(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search courses or teachers',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(_search.clear),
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
                  selected: _savedOnly,
                  onSelected: (v) => setState(() => _savedOnly = v),
                ),
                for (final c in categories)
                  FilterChip(
                    label: Text(c),
                    selected: _category == c,
                    onSelected: (v) => setState(() => _category = v ? c : null),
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
                  title: _isFiltered
                      ? 'No matching courses'
                      : 'No courses available',
                  actionLabel: _isFiltered ? 'Clear filters' : null,
                  onAction: () => setState(() {
                    _search.clear();
                    _category = null;
                    _savedOnly = false;
                  }),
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
