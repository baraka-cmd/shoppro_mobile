import 'package:dio/dio.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_client.dart';
import '../../../products/data/models/product_model.dart';
import '../../../products/data/models/seller_summary_model.dart';
import '../../domain/entities/store_page.dart';

class StoreApi {
  final Dio _dio;

  StoreApi({Dio? dio}) : _dio = dio ?? ApiClient().dio;

  Future<StorePage<SellerSummaryModel>> getStores({
    String? query,
    String? country,
    bool? featured,
    int page = 1,
    int perPage = 15,
  }) async {
    final response = await _dio.get(
      ApiConstants.stores,
      queryParameters: {
        if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
        if (country != null && country.isNotEmpty) 'country': country,
        if (featured != null) 'featured': featured ? 1 : 0,
        'page': page,
        'per_page': perPage,
      },
    );

    final data = response.data;
    if (data is! Map || data['success'] != true || data['data'] is! List) {
      throw const FormatException(
        'Réponse invalide lors du chargement des boutiques.',
      );
    }

    return _parsePage(
      data,
      (json) => SellerSummaryModel.fromJson(json),
      'boutiques',
    );
  }

  Future<SellerSummaryModel> getStore(String slug) async {
    final response = await _dio.get(
      '${ApiConstants.storeDetails}${Uri.encodeComponent(slug)}',
    );

    final data = response.data;
    if (data is! Map || data['success'] != true || data['data'] is! Map) {
      throw const FormatException(
        'Réponse invalide lors du chargement de la boutique.',
      );
    }

    return SellerSummaryModel.fromJson(
      Map<String, dynamic>.from(data['data'] as Map),
    );
  }

  Future<StorePage<ProductModel>> getStoreProducts({
    required String slug,
    int page = 1,
    int perPage = 15,
  }) async {
    final response = await _dio.get(
      '${ApiConstants.storeProducts}${Uri.encodeComponent(slug)}/products',
      queryParameters: {'page': page, 'per_page': perPage},
    );

    final data = response.data;
    if (data is! Map || data['success'] != true || data['data'] is! List) {
      throw const FormatException(
        'Réponse invalide lors du chargement des produits de la boutique.',
      );
    }

    return _parsePage(
      data,
      (json) => ProductModel.fromJson(json),
      'produits de la boutique',
    );
  }

  StorePage<T> _parsePage<T>(
    Map<dynamic, dynamic> response,
    T Function(Map<String, dynamic>) parseItem,
    String dataLabel,
  ) {
    final rawItems = response['data'];
    final rawPagination = response['pagination'];

    if (rawItems is! List || rawPagination is! Map) {
      throw FormatException('Pagination invalide pour les $dataLabel.');
    }

    final items = <T>[];
    for (final item in rawItems) {
      if (item is! Map) {
        throw FormatException('Élément invalide dans les $dataLabel.');
      }
      items.add(parseItem(Map<String, dynamic>.from(item)));
    }

    final currentPage = _parseInt(rawPagination['current_page']);
    final lastPage = _parseInt(rawPagination['last_page']);
    final total = _parseInt(rawPagination['total']);

    if (currentPage < 1 || lastPage < currentPage || total < 0) {
      throw FormatException(
        'Métadonnées de pagination invalides pour les $dataLabel.',
      );
    }

    return StorePage<T>(
      items: items,
      currentPage: currentPage,
      lastPage: lastPage,
      total: total,
    );
  }

  int _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }
}
