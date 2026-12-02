class StorePage<T> {
  final List<T> items;
  final int currentPage;
  final int lastPage;
  final int total;

  StorePage({
    required List<T> items,
    required this.currentPage,
    required this.lastPage,
    required this.total,
  }) : items = List.unmodifiable(items);

  bool get hasMore => currentPage < lastPage;
}
