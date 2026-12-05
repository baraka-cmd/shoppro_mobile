// ============================================
// PROVIDER : AdminStockProvider
// ============================================
// Provider de gestion d'état pour la gestion des stocks.
// Utilise AdminStockApi directement (pas de StockRepository).
// ============================================

// ============================================
// IMPORTS
// ============================================

// Flutter
import 'package:flutter/material.dart';

// Entities (autres features - stock)
import '../../../stock/domain/entities/stock.dart';
import '../../../products/data/models/product_model.dart';
import '../../../products/domain/entities/product.dart';
import '../../data/models/admin_product_owner_model.dart';

// API Sources (même feature admin)
import '../../data/sources/admin_stock_api.dart';
import '../../data/sources/admin_product_api.dart';

// ============================================
// ENUM D'ÉTAT
// ============================================

/// États possibles du provider stocks admin
enum AdminStockStatus { initial, loading, loaded, updating, error }

// ============================================
// CLASSE PRINCIPALE
// ============================================

/// Provider de gestion des stocks pour l'administration.
///
/// Utilise AdminStockApi pour les appels API directs.
class AdminStockProvider extends ChangeNotifier {
  // ============================================
  // DÉPENDANCES
  // ============================================

  final AdminStockApi _api;
  final AdminProductApi _productApi;

  // ============================================
  // ÉTAT
  // ============================================

  AdminStockStatus _status = AdminStockStatus.initial;
  List<Stock> _stocks = [];
  List<Map<String, dynamic>> _movements = [];
  List<Map<String, dynamic>> _warehouses = [];
  List<Product> _products = [];
  List<AdminProductOwner> _sellers = [];
  String? _errorMessage;
  String? _sellersError;
  int _currentPage = 1;
  final int _perPage = 20;
  bool _hasMore = true;

  // Filtres
  bool _showLowStockOnly = false;
  bool _showOutOfStockOnly = false;
  String _searchQuery = '';
  int? _filterSellerId;
  String? _filterOwnerType;
  bool _isLoadingSellers = false;

  // Statistiques
  int _totalStocks = 0;
  int _lowStocks = 0;
  int _outOfStocks = 0;
  int _totalQuantity = 0;
  int _totalReserved = 0;
  int _totalAvailable = 0;

  // ============================================
  // CONSTRUCTEUR
  // ============================================

  AdminStockProvider({AdminStockApi? api, AdminProductApi? productApi})
    : _api = api ?? AdminStockApi(),
      _productApi = productApi ?? AdminProductApi();

  // ============================================
  // GETTERS
  // ============================================

  AdminStockStatus get status => _status;
  List<Stock> get stocks => List.unmodifiable(_stocks);
  List<Map<String, dynamic>> get movements => List.unmodifiable(_movements);
  List<Map<String, dynamic>> get warehouses => List.unmodifiable(_warehouses);
  List<Product> get products => List.unmodifiable(_products);
  List<AdminProductOwner> get sellers => List.unmodifiable(_sellers);
  String? get errorMessage => _errorMessage;
  String? get sellersError => _sellersError;
  bool get isLoading => _status == AdminStockStatus.loading;
  bool get isLoaded => _status == AdminStockStatus.loaded;
  bool get isUpdating => _status == AdminStockStatus.updating;
  bool get hasError => _status == AdminStockStatus.error;
  int get stocksCount => _totalStocks;
  int get currentPage => _currentPage;
  bool get hasMore => _hasMore;
  bool get isEmpty => _stocks.isEmpty;
  bool get isLoadingSellers => _isLoadingSellers;
  int? get filterSellerId => _filterSellerId;
  String? get filterOwnerType => _filterOwnerType;

  // Filtres
  bool get showLowStockOnly => _showLowStockOnly;
  bool get showOutOfStockOnly => _showOutOfStockOnly;
  String get searchQuery => _searchQuery;

  // Statistiques
  int get totalStocks => _totalStocks;
  int get lowStocks => _lowStocks;
  int get outOfStocks => _outOfStocks;
  int get totalQuantity => _totalQuantity;
  int get totalReserved => _totalReserved;
  int get totalAvailable => _totalAvailable;

  /// Stocks filtrés
  List<Stock> get filteredStocks {
    var result = _stocks;

    if (_showLowStockOnly) {
      result = result.where((s) => s.isLowStock).toList();
    }

    if (_showOutOfStockOnly) {
      result = result.where((s) => s.isOutOfStock).toList();
    }

    if (_searchQuery.isNotEmpty) {
      result = result
          .where(
            (s) => s.productName.toLowerCase().contains(
              _searchQuery.toLowerCase(),
            ),
          )
          .toList();
    }

    return result;
  }

  /// Stocks en alerte (faible ou rupture)
  List<Stock> get alertStocks =>
      _stocks.where((s) => s.isLowStock || s.isOutOfStock).toList();

  /// Nombre d'alertes
  int get alertCount => alertStocks.length;

  /// Vrai s'il y a des alertes
  bool get hasAlerts => alertCount > 0;

  // ============================================
  // ACTIONS PRINCIPALES
  // ============================================

  /// Charge les stocks.
  Future<void> loadStocks() async {
    _status = AdminStockStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _api.getStocks(
        page: 1,
        perPage: _perPage,
        search: _searchQuery,
        status: _requestedStatus,
        sellerId: _filterSellerId,
        ownerType: _filterOwnerType,
      );
      final data = response['data'];

      if (data is List) {
        _stocks = data
            .whereType<Map>()
            .map((e) => Stock.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }

      _currentPage = 1;
      _hasMore = _hasMoreFromResponse(response);
      _totalStocks = _totalFromResponse(response, _stocks.length);
      await _loadStatistics();
      _status = AdminStockStatus.loaded;
    } catch (e) {
      _errorMessage = e.toString();
      _status = AdminStockStatus.error;
      debugPrint('Erreur loadStocks: $e');
    }

    notifyListeners();
  }

  /// Rafraîchit sans loader.
  Future<void> refreshStocks() async {
    try {
      final response = await _api.getStocks(
        page: 1,
        perPage: _perPage,
        search: _searchQuery,
        status: _requestedStatus,
        sellerId: _filterSellerId,
        ownerType: _filterOwnerType,
      );
      final data = response['data'];

      if (data is List) {
        _stocks = data
            .whereType<Map>()
            .map((e) => Stock.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }

      _currentPage = 1;
      _hasMore = _hasMoreFromResponse(response);
      _totalStocks = _totalFromResponse(response, _stocks.length);
      await _loadStatistics();
      _status = AdminStockStatus.loaded;
    } catch (e) {
      _errorMessage = e.toString();
      debugPrint('Erreur refreshStocks: $e');
    }

    notifyListeners();
  }

  Future<void> loadMoreStocks() async {
    if (!_hasMore || _status == AdminStockStatus.loading) return;
    try {
      final nextPage = _currentPage + 1;
      final response = await _api.getStocks(
        page: nextPage,
        perPage: _perPage,
        search: _searchQuery,
        status: _requestedStatus,
        sellerId: _filterSellerId,
        ownerType: _filterOwnerType,
      );
      final data = response['data'];
      if (data is! List) {
        throw const FormatException('Format de la page de stocks invalide.');
      }
      final pageStocks = data
          .whereType<Map>()
          .map((item) => Stock.fromJson(Map<String, dynamic>.from(item)))
          .toList();
      _stocks = [..._stocks, ...pageStocks];
      _currentPage = nextPage;
      _hasMore = _hasMoreFromResponse(response);
      _totalStocks = _totalFromResponse(response, _totalStocks);
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      debugPrint('Erreur loadMoreStocks: $e');
      notifyListeners();
    }
  }

  /// Charge les mouvements de stock.
  Future<void> loadMovements({int? productId}) async {
    try {
      final response = await _api.getMovements(productId: productId);
      final data = response['data'];

      if (data is List) {
        _movements = data
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }

      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      debugPrint('Erreur loadMovements: $e');
      notifyListeners();
    }
  }

  Future<void> loadCreateOptions() async {
    final results = await Future.wait([
      _api.getWarehouses(),
      _productApi.getProducts(perPage: 50),
    ]);
    _warehouses = results[0] as List<Map<String, dynamic>>;
    final productResponse = results[1] as Map<String, dynamic>;
    final productData = productResponse['data'];
    if (productData is! List) {
      throw const FormatException('Format des produits invalide.');
    }
    _products = productData
        .whereType<Map>()
        .map((item) => ProductModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
    notifyListeners();
  }

  Future<void> loadSellers() async {
    _isLoadingSellers = true;
    _sellersError = null;
    notifyListeners();
    try {
      final sellers = await _productApi.getOwners();
      _sellers = sellers.map(AdminProductOwner.fromJson).toList();
    } catch (e) {
      _sellersError = e.toString();
      debugPrint('Erreur loadSellers: $e');
    } finally {
      _isLoadingSellers = false;
      notifyListeners();
    }
  }

  // ============================================
  // FILTRES
  // ============================================

  /// Toggle le filtre stock faible.
  void toggleLowStockFilter() {
    _showLowStockOnly = !_showLowStockOnly;
    if (_showLowStockOnly) _showOutOfStockOnly = false;
    loadStocks();
  }

  /// Toggle le filtre rupture.
  void toggleOutOfStockFilter() {
    _showOutOfStockOnly = !_showOutOfStockOnly;
    if (_showOutOfStockOnly) _showLowStockOnly = false;
    loadStocks();
  }

  /// Recherche par nom de produit.
  void search(String query) {
    _searchQuery = query;
    loadStocks();
  }

  void filterByOwnerType(String? ownerType) {
    _filterOwnerType = ownerType;
    _filterSellerId = null;
    loadStocks();
  }

  void filterBySeller(int? sellerId) {
    _filterSellerId = sellerId;
    if (sellerId != null) _filterOwnerType = 'seller';
    loadStocks();
  }

  /// Efface les filtres.
  void clearFilters() {
    _showLowStockOnly = false;
    _showOutOfStockOnly = false;
    _searchQuery = '';
    _filterSellerId = null;
    _filterOwnerType = null;
    loadStocks();
  }

  // ============================================
  // ACTIONS STOCK
  // ============================================

  /// Réserve du stock.
  Future<bool> reserveStock(int stockId, int quantity) async {
    _status = AdminStockStatus.updating;
    notifyListeners();

    try {
      await _api.reserveStock(stockId, quantity);
      await refreshStocks();
      _status = AdminStockStatus.loaded;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _status = AdminStockStatus.error;
      debugPrint('Erreur reserveStock: $e');
      notifyListeners();
      return false;
    }
  }

  /// Libère du stock.
  Future<bool> releaseStock(int stockId, int quantity) async {
    _status = AdminStockStatus.updating;
    notifyListeners();

    try {
      await _api.releaseStock(stockId, quantity);
      await refreshStocks();
      _status = AdminStockStatus.loaded;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _status = AdminStockStatus.error;
      debugPrint('Erreur releaseStock: $e');
      notifyListeners();
      return false;
    }
  }

  /// Ajuste le stock.
  Future<bool> adjustStock(
    int stockId,
    int newQuantity, {
    required String note,
  }) async {
    _status = AdminStockStatus.updating;
    notifyListeners();

    try {
      await _api.adjustStock(stockId, newQuantity, note: note);
      await refreshStocks();
      _status = AdminStockStatus.loaded;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _status = AdminStockStatus.error;
      debugPrint('Erreur adjustStock: $e');
      notifyListeners();
      return false;
    }
  }

  Future<bool> createStock(Map<String, dynamic> data) async {
    _status = AdminStockStatus.updating;
    notifyListeners();

    try {
      await _api.createStock(data);
      await refreshStocks();
      _status = AdminStockStatus.loaded;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _status = AdminStockStatus.error;
      debugPrint('Erreur createStock: $e');
      notifyListeners();
      return false;
    }
  }

  /// Vérifie si un stock a une alerte.
  Future<bool> hasStockAlert(int stockId) async {
    return await _api.hasStockAlert(stockId);
  }

  // ============================================
  // HELPERS PRIVÉS
  // ============================================

  String? get _requestedStatus {
    if (_showLowStockOnly) return 'low_stock';
    if (_showOutOfStockOnly) return 'out_of_stock';
    return null;
  }

  Future<void> _loadStatistics() async {
    final response = await _api.getStats();
    final data = response['data'];
    if (data is! Map) {
      throw const FormatException('Format des statistiques de stock invalide.');
    }
    final stats = Map<String, dynamic>.from(data);
    _totalStocks = _parseInt(stats['total_stocks']);
    _lowStocks = _parseInt(stats['low_stocks']);
    _outOfStocks = _parseInt(stats['out_of_stocks']);
    _totalQuantity = _parseInt(stats['total_quantity']);
    _totalReserved = _parseInt(stats['total_reserved']);
    _totalAvailable = _parseInt(stats['total_available']);
  }

  bool _hasMoreFromResponse(Map<String, dynamic> response) {
    final pagination = response['pagination'];
    if (pagination is Map && pagination['has_more'] is bool) {
      return pagination['has_more'] as bool;
    }
    return false;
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

  // ============================================
  // RÉINITIALISATION
  // ============================================

  /// Réinitialise le provider.
  void reset() {
    _status = AdminStockStatus.initial;
    _stocks = [];
    _movements = [];
    _warehouses = [];
    _products = [];
    _sellers = [];
    _errorMessage = null;
    _sellersError = null;
    _currentPage = 1;
    _hasMore = true;
    _totalStocks = 0;
    _showLowStockOnly = false;
    _showOutOfStockOnly = false;
    _searchQuery = '';
    _filterSellerId = null;
    _filterOwnerType = null;
    _isLoadingSellers = false;
    _lowStocks = 0;
    _outOfStocks = 0;
    _totalQuantity = 0;
    _totalReserved = 0;
    _totalAvailable = 0;
    notifyListeners();
  }

  // ============================================
  // TOSTRING
  // ============================================

  @override
  String toString() {
    return 'AdminStockProvider(status: $_status, stocks: ${_stocks.length}, '
        'low: $_lowStocks, out: $_outOfStocks, total: $_totalQuantity)';
  }
}
