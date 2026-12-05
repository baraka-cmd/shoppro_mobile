// ============================================
// API SOURCE : AdminStockApi
// ============================================
// Source de données pour les stocks admin.
// Utilise les endpoints /admin/stocks.
// ============================================

import 'package:dio/dio.dart';
import '../../../../core/network/api_client.dart';

class AdminStockApi {
  final Dio _dio;

  AdminStockApi({Dio? dio}) : _dio = dio ?? ApiClient().dio;

  /// Récupère la liste des stocks.
  Future<Map<String, dynamic>> getStocks({
    int page = 1,
    int perPage = 20,
    String? search,
    String? status,
    int? sellerId,
    String? ownerType,
    int? productId,
  }) async {
    final response = await _dio.get(
      '/admin/stocks',
      queryParameters: {
        'page': page,
        'per_page': perPage,
        if (search?.trim().isNotEmpty == true) 'search': search!.trim(),
        if (status != null) 'status': status,
        if (sellerId != null) 'seller_id': sellerId,
        if (ownerType != null) 'owner_type': ownerType,
        if (productId != null) 'product_id': productId,
      },
    );
    return _parseResponse(response);
  }

  /// Récupère les mouvements de stock.
  Future<Map<String, dynamic>> getMovements({
    int page = 1,
    int perPage = 30,
    int? productId,
  }) async {
    final response = await _dio.get(
      '/admin/stocks/movements',
      queryParameters: {
        'page': page,
        'per_page': perPage,
        if (productId != null) 'product_id': productId,
      },
    );
    return _parseResponse(response);
  }

  Future<List<Map<String, dynamic>>> getWarehouses() async {
    final response = await _dio.get('/admin/stocks/warehouses');
    final data = _parseResponse(response)['data'];
    if (data is! List) {
      throw const FormatException('Format de la liste des entrepôts invalide.');
    }
    return data
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Future<Map<String, dynamic>> createStock(Map<String, dynamic> data) async {
    final response = await _dio.post('/admin/stocks', data: data);
    return _parseResponse(response);
  }

  Future<Map<String, dynamic>> getStats() async {
    final response = await _dio.get('/admin/stocks/stats');
    return _parseResponse(response);
  }

  /// Réserve du stock.
  Future<Map<String, dynamic>> reserveStock(
    int stockId,
    int quantity, {
    String? note,
  }) async {
    final response = await _dio.post(
      '/admin/stocks/$stockId/reserve',
      data: {'quantity': quantity, if (note != null) 'note': note},
    );
    return _parseResponse(response);
  }

  /// Libère du stock réservé.
  Future<Map<String, dynamic>> releaseStock(
    int stockId,
    int quantity, {
    String? note,
  }) async {
    final response = await _dio.post(
      '/admin/stocks/$stockId/release',
      data: {'quantity': quantity, if (note != null) 'note': note},
    );
    return _parseResponse(response);
  }

  /// Ajuste le stock.
  Future<Map<String, dynamic>> adjustStock(
    int stockId,
    int newQuantity, {
    required String note,
  }) async {
    final response = await _dio.post(
      '/admin/stocks/$stockId/adjust',
      data: {'new_quantity': newQuantity, 'note': note},
    );
    return _parseResponse(response);
  }

  /// Vérifie si un stock a une alerte.
  Future<bool> hasStockAlert(int stockId) async {
    final response = await _dio.get('/admin/stocks/$stockId');
    final body = _parseResponse(response);
    final data = body['data'];
    if (data is! Map) {
      throw const FormatException('Format du stock invalide.');
    }
    final stock = Map<String, dynamic>.from(data);
    return stock['is_low_stock'] == true || stock['is_out_of_stock'] == true;
  }

  Map<String, dynamic> _parseResponse(Response response) {
    final data = response.data;
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    return {'data': data};
  }
}
