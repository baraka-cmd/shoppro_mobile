class ShippingMethodQuote {
  final int id;
  final String code;
  final String name;
  final int minDeliveryDays;
  final int maxDeliveryDays;
  final double subtotal;
  final double shippingFee;
  final double total;
  final String quoteToken;
  final String pricingNote;
  final List<ShippingQuoteGroup> groups;

  const ShippingMethodQuote({
    required this.id,
    required this.code,
    required this.name,
    required this.minDeliveryDays,
    required this.maxDeliveryDays,
    required this.subtotal,
    required this.shippingFee,
    required this.total,
    required this.quoteToken,
    required this.pricingNote,
    required this.groups,
  });

  String get deliveryTimeLabel {
    if (minDeliveryDays == maxDeliveryDays) {
      return '$minDeliveryDays jour(s)';
    }
    return '$minDeliveryDays à $maxDeliveryDays jours';
  }

  String formatAmount(double amount) {
    final value = amount.toStringAsFixed(0);
    final buffer = StringBuffer();
    for (var index = 0; index < value.length; index++) {
      buffer.write(value[index]);
      if ((value.length - 1 - index) % 3 == 0 && index != value.length - 1) {
        buffer.write(' ');
      }
    }
    return '$buffer FCFA';
  }

  String get formattedShippingFee => formatAmount(shippingFee);
  String get formattedSubtotal => formatAmount(subtotal);
  String get formattedTotal => formatAmount(total);

  factory ShippingMethodQuote.fromJson(Map<String, dynamic> json) {
    int parseInt(dynamic value) =>
        value is num ? value.toInt() : int.tryParse('$value') ?? 0;
    double parseDouble(dynamic value) =>
        value is num ? value.toDouble() : double.tryParse('$value') ?? 0;

    return ShippingMethodQuote(
      id: parseInt(json['id']),
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      minDeliveryDays: parseInt(json['min_delivery_days']),
      maxDeliveryDays: parseInt(json['max_delivery_days']),
      subtotal: parseDouble(json['subtotal']),
      shippingFee: parseDouble(json['shipping_fee']),
      total: parseDouble(json['total']),
      quoteToken: json['quote_token']?.toString() ?? '',
      pricingNote: json['pricing_note']?.toString() ?? '',
      groups: (json['groups'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map(
            (group) =>
                ShippingQuoteGroup.fromJson(Map<String, dynamic>.from(group)),
          )
          .toList(growable: false),
    );
  }
}

class ShippingQuoteGroup {
  final String label;
  final int itemsCount;
  final double subtotal;
  final double shippingFee;

  const ShippingQuoteGroup({
    required this.label,
    required this.itemsCount,
    required this.subtotal,
    required this.shippingFee,
  });

  factory ShippingQuoteGroup.fromJson(Map<String, dynamic> json) {
    int parseInt(dynamic value) =>
        value is num ? value.toInt() : int.tryParse('$value') ?? 0;
    double parseDouble(dynamic value) =>
        value is num ? value.toDouble() : double.tryParse('$value') ?? 0;
    final seller = json['seller'];

    return ShippingQuoteGroup(
      label: seller is Map && seller['shop_name'] != null
          ? seller['shop_name'].toString()
          : json['label']?.toString() ?? 'ShopPro',
      itemsCount: parseInt(json['items_count']),
      subtotal: parseDouble(json['subtotal']),
      shippingFee: parseDouble(json['shipping_fee']),
    );
  }
}
