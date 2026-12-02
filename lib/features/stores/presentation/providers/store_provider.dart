import 'package:flutter/foundation.dart';
import '../../../products/domain/entities/product.dart';
import '../../../products/domain/entities/seller_summary.dart';
import '../../data/repositories/store_repository_impl.dart';
import '../../domain/repositories/store_repository.dart';

enum StoreLoadStatus { initial, loading, loaded, error }

class StoreProvider extends ChangeNotifier {
  final StoreRepository _repository;

  StoreProvider({StoreRepository? repository})
    : _repository = repository ?? StoreRepositoryImpl();

  final List<SellerSummary> _stores = [];
  final List<Product> _storeProducts = [];

  StoreLoadStatus _storesStatus = StoreLoadStatus.initial;
  StoreLoadStatus _storeDetailsStatus = StoreLoadStatus.initial;
  StoreLoadStatus _storeProductsStatus = StoreLoadStatus.initial;
  String? _storesError;
  String? _storesMoreError;
  String? _storeDetailsError;
  String? _storeProductsError;
  String? _storeProductsMoreError;
  String _storesQuery = '';
  String? _activeStoreSlug;
  SellerSummary? _currentStore;
  int _storesPage = 0;
  int _storeProductsPage = 0;
  int _storesRequestId = 0;
  int _storeDetailsRequestId = 0;
  int _storeProductsRequestId = 0;
  bool _hasMoreStores = true;
  bool _hasMoreStoreProducts = true;
  bool _isLoadingMoreStores = false;
  bool _isLoadingMoreStoreProducts = false;
  bool _disposed = false;

  List<SellerSummary> get stores => List.unmodifiable(_stores);
  List<Product> get storeProducts => List.unmodifiable(_storeProducts);
  StoreLoadStatus get storesStatus => _storesStatus;
  StoreLoadStatus get storeDetailsStatus => _storeDetailsStatus;
  StoreLoadStatus get storeProductsStatus => _storeProductsStatus;
  String? get storesError => _storesError;
  String? get storesMoreError => _storesMoreError;
  String? get storeDetailsError => _storeDetailsError;
  String? get storeProductsError => _storeProductsError;
  String? get storeProductsMoreError => _storeProductsMoreError;
  String get storesQuery => _storesQuery;
  String? get activeStoreSlug => _activeStoreSlug;
  SellerSummary? get currentStore => _currentStore;
  bool get hasMoreStores => _hasMoreStores;
  bool get hasMoreStoreProducts => _hasMoreStoreProducts;
  bool get isLoadingMoreStores => _isLoadingMoreStores;
  bool get isLoadingMoreStoreProducts => _isLoadingMoreStoreProducts;

  Future<void> loadStores({
    String? query,
    bool refresh = false,
    int perPage = 15,
  }) async {
    final normalizedQuery = (query ?? _storesQuery).trim();
    final queryChanged = normalizedQuery != _storesQuery;

    if (!refresh &&
        !queryChanged &&
        (_storesStatus == StoreLoadStatus.loading ||
            _storesStatus == StoreLoadStatus.loaded)) {
      return;
    }

    final requestId = ++_storesRequestId;
    _storesQuery = normalizedQuery;
    _storesPage = 0;
    _hasMoreStores = true;
    _isLoadingMoreStores = false;
    if (queryChanged) _stores.clear();
    _storesError = null;
    _storesMoreError = null;
    _storesStatus = StoreLoadStatus.loading;
    _notify();

    try {
      final result = await _repository.getStores(
        query: normalizedQuery.isEmpty ? null : normalizedQuery,
        page: 1,
        perPage: perPage,
      );
      if (!_isCurrentStoresRequest(requestId)) return;

      _replaceStores(result.items);
      _storesPage = result.currentPage;
      _hasMoreStores = result.hasMore;
      _storesStatus = StoreLoadStatus.loaded;
    } catch (error) {
      if (!_isCurrentStoresRequest(requestId)) return;
      _storesError = _messageFrom(error);
      _storesStatus = StoreLoadStatus.error;
    } finally {
      if (_isCurrentStoresRequest(requestId)) _notify();
    }
  }

  Future<void> loadMoreStores({int perPage = 15}) async {
    if (_isLoadingMoreStores ||
        _storesStatus != StoreLoadStatus.loaded ||
        !_hasMoreStores) {
      return;
    }

    final requestId = _storesRequestId;
    final nextPage = _storesPage + 1;
    _isLoadingMoreStores = true;
    _storesMoreError = null;
    _notify();

    try {
      final result = await _repository.getStores(
        query: _storesQuery.isEmpty ? null : _storesQuery,
        page: nextPage,
        perPage: perPage,
      );
      if (!_isCurrentStoresRequest(requestId)) return;

      _appendStores(result.items);
      _storesPage = result.currentPage;
      _hasMoreStores = result.hasMore;
    } catch (error) {
      if (!_isCurrentStoresRequest(requestId)) return;
      _storesMoreError = _messageFrom(error);
    } finally {
      if (_isCurrentStoresRequest(requestId)) {
        _isLoadingMoreStores = false;
        _notify();
      }
    }
  }

  Future<void> loadStore(String slug, {bool refresh = false}) async {
    final normalizedSlug = slug.trim();
    if (normalizedSlug.isEmpty) {
      _activeStoreSlug = null;
      _currentStore = null;
      _storeDetailsError = 'Boutique introuvable.';
      _storeDetailsStatus = StoreLoadStatus.error;
      _notify();
      return;
    }

    final storeChanged = normalizedSlug != _activeStoreSlug;
    if (storeChanged) {
      _activeStoreSlug = normalizedSlug;
      _currentStore = null;
      _storeProducts.clear();
      _storeDetailsStatus = StoreLoadStatus.initial;
      _storeProductsStatus = StoreLoadStatus.initial;
      _storeDetailsError = null;
      _storeProductsError = null;
      _storeProductsMoreError = null;
      _storeProductsPage = 0;
      _hasMoreStoreProducts = true;
      _isLoadingMoreStoreProducts = false;
      _storeDetailsRequestId++;
      _storeProductsRequestId++;
    }

    await Future.wait([
      loadStoreDetails(normalizedSlug, refresh: refresh || storeChanged),
      loadStoreProducts(normalizedSlug, refresh: refresh || storeChanged),
    ]);
  }

  Future<void> loadStoreDetails(String slug, {bool refresh = false}) async {
    if (slug != _activeStoreSlug) return;
    if (!refresh &&
        (_storeDetailsStatus == StoreLoadStatus.loading ||
            _storeDetailsStatus == StoreLoadStatus.loaded)) {
      return;
    }

    final requestId = ++_storeDetailsRequestId;
    _storeDetailsStatus = StoreLoadStatus.loading;
    _storeDetailsError = null;
    _notify();

    try {
      final store = await _repository.getStore(slug);
      if (!_isCurrentStoreDetailsRequest(slug, requestId)) return;
      _currentStore = store;
      _storeDetailsStatus = StoreLoadStatus.loaded;
    } catch (error) {
      if (!_isCurrentStoreDetailsRequest(slug, requestId)) return;
      _storeDetailsError = _messageFrom(error);
      _storeDetailsStatus = StoreLoadStatus.error;
    } finally {
      if (_isCurrentStoreDetailsRequest(slug, requestId)) _notify();
    }
  }

  Future<void> loadStoreProducts(
    String slug, {
    bool refresh = false,
    int perPage = 15,
  }) async {
    if (slug != _activeStoreSlug) return;
    if (!refresh &&
        (_storeProductsStatus == StoreLoadStatus.loading ||
            _storeProductsStatus == StoreLoadStatus.loaded)) {
      return;
    }

    final requestId = ++_storeProductsRequestId;
    _storeProductsPage = 0;
    _hasMoreStoreProducts = true;
    _isLoadingMoreStoreProducts = false;
    _storeProductsError = null;
    _storeProductsMoreError = null;
    _storeProductsStatus = StoreLoadStatus.loading;
    _notify();

    try {
      final result = await _repository.getStoreProducts(
        slug: slug,
        page: 1,
        perPage: perPage,
      );
      if (!_isCurrentStoreProductsRequest(slug, requestId)) return;

      _replaceProducts(result.items);
      _storeProductsPage = result.currentPage;
      _hasMoreStoreProducts = result.hasMore;
      _storeProductsStatus = StoreLoadStatus.loaded;
    } catch (error) {
      if (!_isCurrentStoreProductsRequest(slug, requestId)) return;
      _storeProductsError = _messageFrom(error);
      _storeProductsStatus = StoreLoadStatus.error;
    } finally {
      if (_isCurrentStoreProductsRequest(slug, requestId)) _notify();
    }
  }

  Future<void> loadMoreStoreProducts({int perPage = 15}) async {
    final slug = _activeStoreSlug;
    if (slug == null ||
        _isLoadingMoreStoreProducts ||
        _storeProductsStatus != StoreLoadStatus.loaded ||
        !_hasMoreStoreProducts) {
      return;
    }

    final requestId = _storeProductsRequestId;
    final nextPage = _storeProductsPage + 1;
    _isLoadingMoreStoreProducts = true;
    _storeProductsMoreError = null;
    _notify();

    try {
      final result = await _repository.getStoreProducts(
        slug: slug,
        page: nextPage,
        perPage: perPage,
      );
      if (!_isCurrentStoreProductsRequest(slug, requestId)) return;

      _appendProducts(result.items);
      _storeProductsPage = result.currentPage;
      _hasMoreStoreProducts = result.hasMore;
    } catch (error) {
      if (!_isCurrentStoreProductsRequest(slug, requestId)) return;
      _storeProductsMoreError = _messageFrom(error);
    } finally {
      if (_isCurrentStoreProductsRequest(slug, requestId)) {
        _isLoadingMoreStoreProducts = false;
        _notify();
      }
    }
  }

  bool _isCurrentStoresRequest(int requestId) =>
      !_disposed && requestId == _storesRequestId;

  bool _isCurrentStoreDetailsRequest(String slug, int requestId) =>
      !_disposed &&
      slug == _activeStoreSlug &&
      requestId == _storeDetailsRequestId;

  bool _isCurrentStoreProductsRequest(String slug, int requestId) =>
      !_disposed &&
      slug == _activeStoreSlug &&
      requestId == _storeProductsRequestId;

  void _replaceStores(List<SellerSummary> stores) {
    _stores
      ..clear()
      ..addAll(stores);
  }

  void _appendStores(List<SellerSummary> stores) {
    final existingIds = _stores.map((store) => store.id).toSet();
    _stores.addAll(stores.where((store) => existingIds.add(store.id)));
  }

  void _replaceProducts(List<Product> products) {
    _storeProducts
      ..clear()
      ..addAll(products);
  }

  void _appendProducts(List<Product> products) {
    final existingIds = _storeProducts.map((product) => product.id).toSet();
    _storeProducts.addAll(
      products.where((product) => existingIds.add(product.id)),
    );
  }

  String _messageFrom(Object error) =>
      error.toString().replaceFirst('Exception: ', '');

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
