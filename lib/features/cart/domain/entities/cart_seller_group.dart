import '../../../products/domain/entities/seller_summary.dart';
import 'cart_item.dart';

class CartSellerGroup {
  final SellerSummary? seller;
  final bool sellerIdentityKnown;
  final List<CartItem> items;

  const CartSellerGroup({
    required this.seller,
    required this.sellerIdentityKnown,
    required this.items,
  });

  String get label {
    if (!sellerIdentityKnown) return 'Vendeur à confirmer';
    if (seller == null) return 'ShopPro';
    return seller!.shopName.isEmpty ? 'Boutique' : seller!.shopName;
  }

  double get subtotal => items.fold(0, (sum, item) => sum + item.subtotal);

  int get totalQuantity => items.fold(0, (sum, item) => sum + item.quantity);

  String formattedSubtotal(String currency) {
    final amount = subtotal.toStringAsFixed(0);
    final buffer = StringBuffer();
    for (int i = 0; i < amount.length; i++) {
      buffer.write(amount[i]);
      if ((amount.length - 1 - i) % 3 == 0 && i != amount.length - 1) {
        buffer.write(' ');
      }
    }
    return '$buffer $currency';
  }
}
