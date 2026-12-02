import '../../../products/domain/entities/product.dart';
import '../../../products/domain/entities/seller_summary.dart';
import '../../domain/entities/store_page.dart';
import '../../domain/repositories/store_repository.dart';
import '../sources/store_api.dart';

class StoreRepositoryImpl implements StoreRepository {
  final StoreApi _storeApi;

  StoreRepositoryImpl({StoreApi? storeApi})
    : _storeApi = storeApi ?? StoreApi();

  @override
  Future<StorePage<SellerSummary>> getStores({
    String? query,
    int page = 1,
    int perPage = 15,
  }) async {
    final result = await _storeApi.getStores(
      query: query,
      page: page,
      perPage: perPage,
    );

    return StorePage<SellerSummary>(
      items: result.items.map<SellerSummary>((store) => store).toList(),
      currentPage: result.currentPage,
      lastPage: result.lastPage,
      total: result.total,
    );
  }

  @override
  Future<SellerSummary> getStore(String slug) async {
    return await _storeApi.getStore(slug);
  }

  @override
  Future<StorePage<Product>> getStoreProducts({
    required String slug,
    int page = 1,
    int perPage = 15,
  }) async {
    final result = await _storeApi.getStoreProducts(
      slug: slug,
      page: page,
      perPage: perPage,
    );

    return StorePage<Product>(
      items: result.items.map<Product>((product) => product).toList(),
      currentPage: result.currentPage,
      lastPage: result.lastPage,
      total: result.total,
    );
  }
}
