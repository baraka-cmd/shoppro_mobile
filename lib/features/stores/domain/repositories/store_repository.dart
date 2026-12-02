import '../../../products/domain/entities/product.dart';
import '../../../products/domain/entities/seller_summary.dart';
import '../entities/store_page.dart';

abstract class StoreRepository {
  Future<StorePage<SellerSummary>> getStores({
    String? query,
    int page = 1,
    int perPage = 15,
  });

  Future<SellerSummary> getStore(String slug);

  Future<StorePage<Product>> getStoreProducts({
    required String slug,
    int page = 1,
    int perPage = 15,
  });
}
