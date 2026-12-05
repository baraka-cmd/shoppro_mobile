// ============================================
// PROVIDER : AdminProductProvider
// ============================================
// Provider de gestion d'état pour le CRUD des produits.
// Utilise le ProductRepository existant (méthodes compatibles).
// ============================================

// ============================================
// IMPORTS
// ============================================

// Flutter
import 'package:flutter/material.dart';

// Entities (autres features)
import '../../../products/domain/entities/product.dart';
import '../../../products/domain/entities/category.dart';
import '../../../products/domain/entities/brand.dart';
import '../../../products/data/models/product_model.dart';
import '../../../products/data/models/category_model.dart';
import '../../../products/data/models/brand_model.dart';
import '../../data/models/admin_product_owner_model.dart';
import '../../data/sources/admin_product_api.dart';
import '../../data/sources/admin_category_api.dart';
import '../../data/sources/admin_brand_api.dart';
// ============================================
// ENUM D'ÉTAT
// ============================================

/// États possibles du provider produits admin
enum AdminProductStatus {
  initial,
  loading,
  loaded,
  loadingMore,
  saving,
  deleting,
  error,
}

// ============================================
// CLASSE PRINCIPALE
// ============================================

/// Provider de gestion des produits pour l'administration.
///
/// Réutilise le ProductRepository existant pour éviter les doublons.
class AdminProductProvider extends ChangeNotifier {
  // ============================================
  // DÉPENDANCES
  // ============================================

  final AdminProductApi _productApi;
  final AdminCategoryApi _categoryApi;
  final AdminBrandApi _brandApi;

  // ============================================
  // ÉTAT
  // ============================================

  AdminProductStatus _status = AdminProductStatus.initial;
  List<Product> _products = [];
  List<Category> _categories = [];
  List<Brand> _brands = [];
  List<AdminProductOwner> _owners = [];
  String? _errorMessage;
  int _currentPage = 1;
  final int _perPage = 20;
  bool _hasMore = true;
  int _totalProducts = 0;

  // Filtres
  int? _filterCategoryId;
  int? _filterBrandId;
  int? _filterSellerId;
  String? _filterOwnerType;
  String? _filterStatus;
  String? _filterVisibility;
  bool? _filterOnSale;
  bool? _filterInStock;
  String _searchQuery = '';
  final String _sortBy = 'created_at';
  final String _sortDirection = 'desc';

  // Sélection
  final Set<int> _selectedIds = {};

  // Statistiques
  int _activeProducts = 0;
  int _inactiveProducts = 0;
  int _onSaleProducts = 0;
  int _outOfStockProducts = 0;
  int _lowStockProducts = 0;

  // ============================================
  // CONSTRUCTEUR
  // ============================================

  AdminProductProvider({
    AdminProductApi? productApi,
    AdminCategoryApi? categoryApi,
    AdminBrandApi? brandApi,
  }) : _productApi = productApi ?? AdminProductApi(),
       _categoryApi = categoryApi ?? AdminCategoryApi(),
       _brandApi = brandApi ?? AdminBrandApi();

  // ============================================
  // GETTERS
  // ============================================

  AdminProductStatus get status => _status;
  List<Product> get products => List.unmodifiable(_products);
  List<Category> get categories => List.unmodifiable(_categories);
  List<Brand> get brands => List.unmodifiable(_brands);
  List<AdminProductOwner> get owners => List.unmodifiable(_owners);
  String? get errorMessage => _errorMessage;
  int get currentPage => _currentPage;
  int get perPage => _perPage;
  bool get hasMore => _hasMore;
  bool get isLoading => _status == AdminProductStatus.loading;
  bool get isLoaded => _status == AdminProductStatus.loaded;
  bool get isLoadingMore => _status == AdminProductStatus.loadingMore;
  bool get isSaving => _status == AdminProductStatus.saving;
  bool get isDeleting => _status == AdminProductStatus.deleting;
  bool get hasError => _status == AdminProductStatus.error;
  int get productsCount => _totalProducts;
  bool get isEmpty => _products.isEmpty;
  int? get filterCategoryId => _filterCategoryId;
  int? get filterBrandId => _filterBrandId;
  int? get filterSellerId => _filterSellerId;
  String? get filterOwnerType => _filterOwnerType;
  String? get filterStatus => _filterStatus;
  String? get filterVisibility => _filterVisibility;
  bool get hasSelection => _selectedIds.isNotEmpty;
  int get selectedCount => _selectedIds.length;
  List<int> get selectedIds => List.unmodifiable(_selectedIds);

  // Statistiques
  int get activeProducts => _activeProducts;
  int get inactiveProducts => _inactiveProducts;
  int get onSaleProducts => _onSaleProducts;
  int get outOfStockProducts => _outOfStockProducts;
  int get lowStockProducts => _lowStockProducts;

  /// Produits actifs
  List<Product> get activeProductList =>
      _products.where((p) => p.isActive).toList();

  /// Produits en promotion
  List<Product> get onSaleProductList =>
      _products.where((p) => p.isOnSale).toList();

  /// Produits en rupture de stock
  List<Product> get outOfStockProductList =>
      _products.where((p) => !p.isInStock).toList();

  /// Produits avec stock faible
  List<Product> get lowStockProductList =>
      _products.where((p) => p.isInStock && p.stock <= p.minStock).toList();

  // ============================================
  // ACTIONS PRINCIPALES
  // ============================================

  /// Charge la première page des produits.
  Future<void> loadProducts() async {
    _status = AdminProductStatus.loading;
    _errorMessage = null;
    _currentPage = 1;
    notifyListeners();

    try {
      final response = await _productApi.getProducts(
        page: _currentPage,
        perPage: _perPage,
        search: _searchQuery,
        categoryId: _filterCategoryId,
        brandId: _filterBrandId,
        sellerId: _filterSellerId,
        ownerType: _filterOwnerType,
        status: _filterStatus,
        visibility: _filterVisibility,
        isOnSale: _filterOnSale,
        inStock: _filterInStock,
        sortBy: _sortBy,
        sortDirection: _sortDirection,
      );
      _products = _productListFromResponse(response);
      _totalProducts = _totalFromResponse(response, _products.length);
      _hasMore = _hasMoreFromResponse(response, _products.length);
      _status = AdminProductStatus.loaded;
      await Future.wait([
        _loadCategories(),
        _loadBrands(),
        _loadOwners(),
        _loadStatistics(),
      ]);
    } catch (e) {
      _errorMessage = e.toString();
      _status = AdminProductStatus.error;
      debugPrint('Erreur loadProducts: $e');
    }

    notifyListeners();
  }

  /// Charge la page suivante.
  Future<void> loadMoreProducts() async {
    if (_status == AdminProductStatus.loadingMore || !_hasMore) return;

    _status = AdminProductStatus.loadingMore;
    notifyListeners();

    try {
      final nextPage = _currentPage + 1;
      final response = await _productApi.getProducts(
        page: nextPage,
        perPage: _perPage,
        search: _searchQuery,
        categoryId: _filterCategoryId,
        brandId: _filterBrandId,
        sellerId: _filterSellerId,
        ownerType: _filterOwnerType,
        status: _filterStatus,
        visibility: _filterVisibility,
        isOnSale: _filterOnSale,
        inStock: _filterInStock,
        sortBy: _sortBy,
        sortDirection: _sortDirection,
      );
      final pageProducts = _productListFromResponse(response);
      _products = [..._products, ...pageProducts];
      _totalProducts = _totalFromResponse(response, _totalProducts);
      _currentPage = nextPage;
      _hasMore = _hasMoreFromResponse(response, pageProducts.length);
      _status = AdminProductStatus.loaded;
    } catch (e) {
      _errorMessage = e.toString();
      _status = AdminProductStatus.error;
      debugPrint('Erreur loadMoreProducts: $e');
    }

    notifyListeners();
  }

  /// Rafraîchit sans loader.
  Future<void> refreshProducts() async {
    try {
      final response = await _productApi.getProducts(
        page: 1,
        perPage: _perPage,
        search: _searchQuery,
        categoryId: _filterCategoryId,
        brandId: _filterBrandId,
        sellerId: _filterSellerId,
        ownerType: _filterOwnerType,
        status: _filterStatus,
        visibility: _filterVisibility,
        isOnSale: _filterOnSale,
        inStock: _filterInStock,
        sortBy: _sortBy,
        sortDirection: _sortDirection,
      );
      _products = _productListFromResponse(response);
      _totalProducts = _totalFromResponse(response, _products.length);
      _currentPage = 1;
      _hasMore = _hasMoreFromResponse(response, _products.length);
      _status = AdminProductStatus.loaded;
      await _loadStatistics();
    } catch (e) {
      _errorMessage = e.toString();
      debugPrint('Erreur refreshProducts: $e');
    }

    notifyListeners();
  }

  Future<Product> getProduct(int id) => _productApi.getProduct(id);

  // ============================================
  // CRUD
  // ============================================

  /// Crée un nouveau produit.
  Future<bool> createProduct(Product product) async {
    _status = AdminProductStatus.saving;
    notifyListeners();

    try {
      final saved = await _productApi.createProduct(product);
      _products.insert(0, saved);
      _totalProducts++;
      await _refreshStatistics();
      _status = AdminProductStatus.loaded;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _status = AdminProductStatus.error;
      debugPrint('Erreur createProduct: $e');
      notifyListeners();
      return false;
    }
  }

  /// Met à jour un produit.
  Future<bool> updateProduct(Product product) async {
    _status = AdminProductStatus.saving;
    notifyListeners();

    try {
      final saved = await _productApi.updateProduct(product);
      final index = _products.indexWhere((p) => p.id == saved.id);
      if (index != -1) {
        _products[index] = saved;
      }
      await _refreshStatistics();
      _status = AdminProductStatus.loaded;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _status = AdminProductStatus.error;
      debugPrint('Erreur updateProduct: $e');
      notifyListeners();
      return false;
    }
  }

  /// Supprime un produit.
  Future<bool> deleteProduct(int id) async {
    _status = AdminProductStatus.deleting;
    notifyListeners();

    try {
      await _productApi.archiveProduct(id);
      _products.removeWhere((p) => p.id == id);
      if (_totalProducts > 0) _totalProducts--;
      _selectedIds.remove(id);
      await _refreshStatistics();
      _status = AdminProductStatus.loaded;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _status = AdminProductStatus.error;
      debugPrint('Erreur deleteProduct: $e');
      notifyListeners();
      return false;
    }
  }

  // ============================================
  // RECHERCHE ET FILTRES
  // ============================================

  /// Recherche des produits dans le catalogue administrateur.
  void searchLocally(String query) {
    _searchQuery = query;
    loadProducts();
  }

  /// Filtre par catégorie.
  void filterByCategory(int? categoryId) {
    _filterCategoryId = categoryId;
    loadProducts();
  }

  /// Filtre par marque.
  void filterByBrand(int? brandId) {
    _filterBrandId = brandId;
    loadProducts();
  }

  void filterByOwnerType(String? ownerType) {
    _filterOwnerType = ownerType;
    _filterSellerId = null;
    loadProducts();
  }

  void filterBySeller(int? sellerId) {
    _filterSellerId = sellerId;
    if (sellerId != null) _filterOwnerType = 'seller';
    loadProducts();
  }

  void filterByStatus(String? status) {
    _filterStatus = status;
    loadProducts();
  }

  void filterByVisibility(String? visibility) {
    _filterVisibility = visibility;
    loadProducts();
  }

  void applyFilters({
    required int? categoryId,
    required int? brandId,
    required int? sellerId,
    required String? ownerType,
    required String? status,
    required String? visibility,
  }) {
    _filterCategoryId = categoryId;
    _filterBrandId = brandId;
    _filterSellerId = sellerId;
    _filterOwnerType = ownerType;
    _filterStatus = status;
    _filterVisibility = visibility;
    loadProducts();
  }

  /// Filtre produits en promotion.
  void filterOnSale(bool? onSale) {
    _filterOnSale = onSale;
    loadProducts();
  }

  /// Filtre produits en stock.
  void filterInStock(bool? inStock) {
    _filterInStock = inStock;
    loadProducts();
  }

  /// Efface les filtres.
  void clearFilters() {
    _filterCategoryId = null;
    _filterBrandId = null;
    _filterSellerId = null;
    _filterOwnerType = null;
    _filterStatus = null;
    _filterVisibility = null;
    _filterOnSale = null;
    _filterInStock = null;
    _searchQuery = '';
    loadProducts();
  }

  // ============================================
  // CATÉGORIES ET MARQUES
  // ============================================

  /// Charge les catégories pour les filtres.
  Future<void> _loadCategories() async {
    try {
      final response = await _categoryApi.getCategories();
      final data = response['data'];
      if (data is! List) {
        throw const FormatException('Format de catégories invalide.');
      }
      _categories = data
          .whereType<Map>()
          .map(
            (item) => CategoryModel.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList();
    } catch (e) {
      _errorMessage = 'Impossible de charger les catégories: $e';
    }
  }

  /// Charge les marques pour les filtres.
  Future<void> _loadBrands() async {
    try {
      final response = await _brandApi.getBrands();
      final data = response['data'];
      if (data is! List) {
        throw const FormatException('Format de marques invalide.');
      }
      _brands = data
          .whereType<Map>()
          .map((item) => BrandModel.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    } catch (e) {
      _errorMessage = 'Impossible de charger les marques: $e';
    }
  }

  Future<void> _loadOwners() async {
    try {
      final owners = await _productApi.getOwners();
      _owners = owners.map(AdminProductOwner.fromJson).toList();
    } catch (e) {
      _errorMessage = 'Impossible de charger les propriétaires: $e';
    }
  }

  Future<void> _loadStatistics() async {
    final response = await _productApi.getStats();
    final data = response['data'];
    if (data is! Map) {
      throw const FormatException('Format des statistiques produits invalide.');
    }
    final stats = Map<String, dynamic>.from(data);
    _activeProducts = _parseInt(stats['active']);
    _inactiveProducts = _parseInt(stats['inactive']);
    _onSaleProducts = _parseInt(stats['on_sale']);
    _outOfStockProducts = _parseInt(stats['out_of_stock']);
    _lowStockProducts = _parseInt(stats['low_stock']);
  }

  Future<void> _refreshStatistics() async {
    try {
      await _loadStatistics();
    } catch (e) {
      _errorMessage =
          'Action terminée, mais les statistiques n’ont pas pu être actualisées: $e';
    }
  }

  // ============================================
  // SÉLECTION
  // ============================================

  /// Toggle la sélection.
  void toggleSelection(int id) {
    if (_selectedIds.contains(id)) {
      _selectedIds.remove(id);
    } else {
      _selectedIds.add(id);
    }
    notifyListeners();
  }

  /// Sélectionne tout.
  void selectAll() {
    _selectedIds.clear();
    _selectedIds.addAll(_products.map((p) => p.id));
    notifyListeners();
  }

  /// Efface la sélection.
  void clearSelection() {
    _selectedIds.clear();
    notifyListeners();
  }

  /// Vérifie la sélection.
  bool isSelected(int id) => _selectedIds.contains(id);

  // ============================================
  // HELPERS PRIVÉS
  // ============================================

  // ============================================
  // RÉINITIALISATION
  // ============================================

  /// Réinitialise le provider.
  void reset() {
    _status = AdminProductStatus.initial;
    _products = [];
    _categories = [];
    _brands = [];
    _owners = [];
    _errorMessage = null;
    _currentPage = 1;
    _hasMore = true;
    _totalProducts = 0;
    _filterCategoryId = null;
    _filterBrandId = null;
    _filterSellerId = null;
    _filterOwnerType = null;
    _filterStatus = null;
    _filterVisibility = null;
    _filterOnSale = null;
    _filterInStock = null;
    _searchQuery = '';
    _selectedIds.clear();
    _activeProducts = 0;
    _inactiveProducts = 0;
    _onSaleProducts = 0;
    _outOfStockProducts = 0;
    _lowStockProducts = 0;
    notifyListeners();
  }

  // ============================================
  // TOSTRING
  // ============================================

  List<Product> _productListFromResponse(Map<String, dynamic> response) {
    final data = response['data'];
    if (data is! List) {
      throw const FormatException(
        'La liste produits est absente de la réponse API.',
      );
    }
    return data
        .whereType<Map>()
        .map((item) => ProductModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  bool _hasMoreFromResponse(Map<String, dynamic> response, int itemCount) {
    final pagination = response['pagination'];
    if (pagination is Map && pagination['has_more'] is bool) {
      return pagination['has_more'] as bool;
    }
    return itemCount >= 20;
  }

  int _totalFromResponse(Map<String, dynamic> response, int fallback) {
    final pagination = response['pagination'];
    if (pagination is Map) return _parseInt(pagination['total']);
    return fallback;
  }

  int _parseInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  @override
  String toString() {
    return 'AdminProductProvider(status: $_status, products: ${_products.length}, '
        'categories: ${_categories.length}, brands: ${_brands.length})';
  }
}
