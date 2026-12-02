import '../../../products/domain/entities/seller_summary.dart';
import 'order_item.dart';
import 'order_shipment.dart';

class OrderSellerGroup {
  final int? sellerId;
  final SellerSummary? seller;
  final bool sellerIdentityKnown;
  final List<OrderItem> items;
  final List<OrderShipment> shipments;

  const OrderSellerGroup({
    required this.sellerId,
    required this.seller,
    required this.sellerIdentityKnown,
    required this.items,
    required this.shipments,
  });

  String get label {
    if (!sellerIdentityKnown) return 'Vendeur à confirmer';
    if (sellerId == null) return 'ShopPro';
    if (seller?.shopName.isNotEmpty == true) return seller!.shopName;
    return 'Boutique partenaire';
  }

  String get statusLabel {
    if (shipments.isNotEmpty) {
      if (shipments.every((shipment) => shipment.status == 'delivered')) {
        return 'Livrée';
      }
      if (shipments.any(
        (shipment) =>
            shipment.status == 'partially_delivered' ||
            shipment.status == 'in_transit' ||
            shipment.status == 'out_for_delivery',
      )) {
        return 'Livraison en cours';
      }
      if (shipments.any((shipment) => shipment.status == 'shipped')) {
        return 'Expédiée';
      }
    }

    if (sellerId == null && sellerIdentityKnown) {
      return 'Pris en charge par ShopPro';
    }

    final statuses = items
        .map((item) => item.sellerStatus)
        .whereType<String>()
        .toSet();
    if (statuses.isEmpty) return 'Statut vendeur indisponible';
    if (statuses.length == 1) {
      return items
          .firstWhere((item) => item.sellerStatus != null)
          .sellerStatusLabel;
    }

    if (statuses.every((status) => status == 'delivered')) return 'Livrée';
    if (statuses.every(
      (status) => status == 'cancelled' || status == 'rejected',
    )) {
      return 'Annulée';
    }
    if (statuses.any(
      (status) => status == 'shipped' || status == 'delivered',
    )) {
      return 'Expédition partielle';
    }
    if (statuses.any(
      (status) =>
          status == 'accepted' ||
          status == 'preparing' ||
          status == 'ready_to_ship',
    )) {
      return 'Préparation en cours';
    }
    return 'En attente du vendeur';
  }

  double get subtotal => items.fold(0, (sum, item) => sum + item.subtotal);

  double get shippingFee =>
      shipments.fold(0, (sum, shipment) => sum + shipment.shippingFee);

  int get totalQuantity => items.fold(0, (sum, item) => sum + item.quantity);
}
