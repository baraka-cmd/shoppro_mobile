import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../../../products/data/models/product_model.dart';
import '../../../products/domain/entities/product.dart';

class AdminProductApi {
  AdminProductApi({Dio? dio}) : _dio = dio ?? ApiClient().dio;

  final Dio _dio;

  Future<Map<String, dynamic>> getProducts({
    int page = 1,
    int perPage = 20,
    String? search,
    int? categoryId,
    int? brandId,
    int? sellerId,
    String? ownerType,
    String? status,
    String? visibility,
    bool? isOnSale,
    bool? inStock,
    String? sortBy,
    String? sortDirection,
  }) async {
    final response = await _dio.get(
      '/admin/products',
      queryParameters: {
        'page': page,
        'per_page': perPage,
        if (search?.trim().isNotEmpty == true) 'search': search!.trim(),
        if (categoryId != null) 'category_id': categoryId,
        if (brandId != null) 'brand_id': brandId,
        if (sellerId != null) 'seller_id': sellerId,
        if (ownerType != null) 'owner_type': ownerType,
        if (status != null) 'status': status,
        if (visibility != null) 'visibility': visibility,
        if (isOnSale != null) 'is_on_sale': isOnSale,
        if (inStock != null) 'in_stock': inStock,
        if (sortBy != null) 'sort_by': sortBy,
        if (sortDirection != null) 'sort_direction': sortDirection,
      },
    );
    return _mapData(response.data);
  }

  Future<Map<String, dynamic>> getStats() async =>
      _mapData((await _dio.get('/admin/products/stats')).data);

  Future<ProductModel> getProduct(int id) async =>
      _productData((await _dio.get('/admin/products/$id')).data);

  Future<List<Map<String, dynamic>>> getOwners({String? search}) async {
    final response = await _dio.get(
      '/admin/products/owners',
      queryParameters: {
        'per_page': 100,
        if (search?.trim().isNotEmpty == true) 'search': search!.trim(),
      },
    );
    return _listData(response.data);
  }

  Future<ProductModel> createProduct(Product product) async {
    final response = await _dio.post(
      '/admin/products',
      data: _payload(product),
    );
    return _productData(response.data);
  }

  Future<ProductModel> updateProduct(Product product) async {
    final response = await _dio.put(
      '/admin/products/${product.id}',
      data: _payload(product, includeOwner: false),
    );
    return _productData(response.data);
  }

  Future<void> archiveProduct(int id) async {
    await _dio.delete('/admin/products/$id');
  }

  Future<List<Map<String, dynamic>>> getProductHistory(int id) async {
    final response = await _dio.get('/admin/products/$id/history');
    return _listData(response.data);
  }

  Map<String, dynamic> _payload(Product product, {bool includeOwner = true}) {
    return {
      'name': product.name,
      'short_description': product.shortDescription,
      'description': product.description,
      'price': product.price,
      'discount_price': product.discountPrice,
      'sku': product.sku,
      'barcode': product.barcode,
      'category_id': product.category?.id,
      'subcategory_id': product.subcategoryId,
      'brand_id': product.brand?.id,
      if (includeOwner) 'seller_id': product.sellerId,
      'is_active': product.isActive,
      'is_featured': product.isFeatured,
      'is_new': product.isNew,
      'is_bestseller': product.isBestseller,
      'is_on_sale': product.isOnSale,
    };
  }

  ProductModel _productData(dynamic response) {
    final data = _mapData(response)['data'];
    if (data is! Map) {
      throw const FormatException('Le produit est absent de la réponse API.');
    }
    return ProductModel.fromJson(Map<String, dynamic>.from(data));
  }

  List<Map<String, dynamic>> _listData(dynamic response) {
    final data = _mapData(response)['data'];
    if (data is! List) {
      throw const FormatException('La liste est absente de la réponse API.');
    }
    return data
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Map<String, dynamic> _mapData(dynamic response) {
    if (response is Map<String, dynamic>) return response;
    if (response is Map) return Map<String, dynamic>.from(response);
    throw const FormatException('Format de réponse API invalide.');
  }
}
