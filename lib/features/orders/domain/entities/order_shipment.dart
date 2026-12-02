import '../../../products/domain/entities/seller_summary.dart';

class OrderShipment {
  final int id;
  final String fulfillmentType;
  final int? sellerId;
  final SellerSummary? seller;
  final List<int> itemIds;
  final String? shippingMethod;
  final double shippingFee;
  final String status;
  final String? carrier;
  final String? trackingNumber;
  final String? trackingUrl;
  final DateTime? estimatedDeliveryAt;
  final DateTime? shippedAt;
  final DateTime? deliveredAt;

  const OrderShipment({
    required this.id,
    required this.fulfillmentType,
    required this.sellerId,
    required this.seller,
    required this.itemIds,
    required this.shippingMethod,
    required this.shippingFee,
    required this.status,
    required this.carrier,
    required this.trackingNumber,
    required this.trackingUrl,
    required this.estimatedDeliveryAt,
    required this.shippedAt,
    required this.deliveredAt,
  });

  bool get isShopPro => fulfillmentType == 'shoppro';

  bool get hasBeenDispatched => const {
    'shipped',
    'in_transit',
    'out_for_delivery',
    'partially_delivered',
    'delivered',
  }.contains(status);

  bool get isTerminal =>
      status == 'delivered' ||
      status == 'cancelled' ||
      status == 'failed' ||
      status == 'returned';

  String get label {
    if (isShopPro) return 'Colis ShopPro';
    return seller?.shopName.isNotEmpty == true
        ? 'Colis ${seller!.shopName}'
        : 'Colis vendeur';
  }

  String get statusLabel => switch (status) {
    'pending' => 'En attente du vendeur',
    'accepted' => 'Acceptée par le vendeur',
    'preparing' => 'En préparation',
    'ready_to_ship' => 'Prête à expédier',
    'shipped' => 'Expédiée',
    'in_transit' => 'En transit',
    'out_for_delivery' => 'En cours de livraison',
    'partially_delivered' => 'Partiellement livrée',
    'delivered' => 'Livrée',
    'cancelled' => 'Annulée',
    'failed' => 'Échec de livraison',
    'returned' => 'Retournée',
    _ => status,
  };

  String get formattedShippingFee {
    if (shippingFee == 0) return 'Gratuite';
    return '${shippingFee.toStringAsFixed(0)} FCFA';
  }

  factory OrderShipment.fromJson(Map<String, dynamic> json) {
    int parseInt(dynamic value) {
      if (value is num) return value.toInt();
      if (value is String) return int.tryParse(value) ?? 0;
      return 0;
    }

    int? parseNullableInt(dynamic value) {
      if (value == null) return null;
      if (value is num) return value.toInt();
      if (value is String) return int.tryParse(value);
      return null;
    }

    String? parseNullableString(dynamic value) {
      final parsed = value?.toString().trim();
      return parsed == null || parsed.isEmpty ? null : parsed;
    }

    DateTime? parseDate(dynamic value) {
      if (value is DateTime) return value;
      if (value is String) return DateTime.tryParse(value);
      return null;
    }

    double parseDouble(dynamic value) {
      if (value is num) return value.toDouble();
      if (value is String) return double.tryParse(value) ?? 0;
      return 0;
    }

    final rawSeller = json['seller'];
    final rawItemIds = json['item_ids'];

    return OrderShipment(
      id: parseInt(json['id']),
      fulfillmentType: json['fulfillment_type']?.toString() ?? 'seller',
      sellerId: parseNullableInt(json['seller_id']),
      seller: rawSeller is Map
          ? SellerSummary.fromJson(Map<String, dynamic>.from(rawSeller))
          : null,
      itemIds: rawItemIds is List
          ? rawItemIds.map(parseInt).toList(growable: false)
          : const [],
      shippingMethod: parseNullableString(json['shipping_method']),
      shippingFee: parseDouble(json['shipping_fee']),
      status: json['status']?.toString() ?? 'pending',
      carrier: parseNullableString(json['carrier']),
      trackingNumber: parseNullableString(json['tracking_number']),
      trackingUrl: parseNullableString(json['tracking_url']),
      estimatedDeliveryAt: parseDate(json['estimated_delivery_at']),
      shippedAt: parseDate(json['shipped_at']),
      deliveredAt: parseDate(json['delivered_at']),
    );
  }
}
