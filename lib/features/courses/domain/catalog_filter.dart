/// What the student is looking for on the Explore page.
class CatalogFilter {
  const CatalogFilter({
    this.search = '',
    this.category,
    this.savedOnly = false,
  });

  final String search;
  final String? category;
  final bool savedOnly;

  bool get isActive =>
      search.trim().isNotEmpty || category != null || savedOnly;
}
