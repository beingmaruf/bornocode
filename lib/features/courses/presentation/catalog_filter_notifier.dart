import 'package:bornocode_task/core/database/app_database.dart';
import 'package:bornocode_task/features/courses/data/course_repository.dart';
import 'package:bornocode_task/features/courses/domain/catalog_filter.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CatalogFilterNotifier extends Notifier<CatalogFilter> {
  @override
  CatalogFilter build() => const CatalogFilter();

  void setSearch(String value) => state = CatalogFilter(
    search: value,
    category: state.category,
    savedOnly: state.savedOnly,
  );

  void setCategory(String? value) => state = CatalogFilter(
    search: state.search,
    category: value,
    savedOnly: state.savedOnly,
  );

  void setSavedOnly(bool value) => state = CatalogFilter(
    search: state.search,
    category: state.category,
    savedOnly: value,
  );

  void clearSearch() {
    ref.read(searchControllerProvider).clear();
    setSearch('');
  }

  void clearAll() {
    ref.read(searchControllerProvider).clear();
    state = const CatalogFilter();
  }
}

final catalogFilterProvider =
    NotifierProvider.autoDispose<CatalogFilterNotifier, CatalogFilter>(
      CatalogFilterNotifier.new,
    );

/// Needed only so that the "clear" buttons can empty the search box.
final searchControllerProvider = Provider.autoDispose<TextEditingController>((
  ref,
) {
  final controller = TextEditingController();
  ref.onDispose(controller.dispose);
  return controller;
});

/// Courses matching the current filter on the Explore page.
final catalogProvider = StreamProvider.autoDispose<List<Course>>((ref) {
  final filter = ref.watch(catalogFilterProvider);
  return ref.watch(courseRepositoryProvider).watchCatalog(filter);
});
