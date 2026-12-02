class DriverShipmentDestination {
  final String? recipientName;
  final String? phone;
  final String address;
  final double? latitude;
  final double? longitude;
  final String? deliveryInstructions;

  const DriverShipmentDestination({
    this.recipientName,
    this.phone,
    required this.address,
    this.latitude,
    this.longitude,
    this.deliveryInstructions,
  });

  factory DriverShipmentDestination.fromJson(Map<String, dynamic> json) {
    String? parseText(dynamic value) {
      final text = value?.toString().trim();
      return text == null || text.isEmpty ? null : text;
    }

    double? parseCoordinate(dynamic value) {
      if (value is num) return value.toDouble();
      return double.tryParse(value?.toString() ?? '');
    }

    return DriverShipmentDestination(
      recipientName: parseText(json['recipient_name']),
      phone: parseText(json['phone']),
      address: parseText(json['address']) ?? 'Adresse non renseignée',
      latitude: parseCoordinate(json['latitude']),
      longitude: parseCoordinate(json['longitude']),
      deliveryInstructions: parseText(json['delivery_instructions']),
    );
  }
}

class DriverShipmentItem {
  final String name;
  final int quantity;

  const DriverShipmentItem({required this.name, required this.quantity});

  factory DriverShipmentItem.fromJson(Map<String, dynamic> json) {
    final rawQuantity = json['quantity'];
    return DriverShipmentItem(
      name: json['name']?.toString() ?? 'Article',
      quantity: rawQuantity is num
          ? rawQuantity.toInt()
          : int.tryParse(rawQuantity?.toString() ?? '') ?? 0,
    );
  }
}

class DriverShipment {
  final int shipmentId;
  final String status;
  final String? orderNumber;
  final int locationUpdateIntervalSeconds;
  final int maximumAccuracyMeters;
  final DriverShipmentDestination? destination;
  final List<DriverShipmentItem> items;

  const DriverShipment({
    required this.shipmentId,
    required this.status,
    this.orderNumber,
    required this.locationUpdateIntervalSeconds,
    required this.maximumAccuracyMeters,
    this.destination,
    this.items = const [],
  });

  bool get isOutForDelivery => status == 'out_for_delivery';

  factory DriverShipment.fromJson(Map<String, dynamic> json) {
    int parseInt(dynamic value, {required int fallback}) {
      if (value is num) return value.toInt();
      return int.tryParse(value?.toString() ?? '') ?? fallback;
    }

    final rawDestination = json['destination'];
    final rawItems = json['items'];

    return DriverShipment(
      shipmentId: parseInt(json['shipment_id'], fallback: 0),
      status: json['status']?.toString() ?? 'unknown',
      orderNumber: json['order_number']?.toString(),
      locationUpdateIntervalSeconds: parseInt(
        json['location_update_interval_seconds'],
        fallback: 15,
      ),
      maximumAccuracyMeters: parseInt(
        json['maximum_accuracy_meters'],
        fallback: 100,
      ),
      destination: rawDestination is Map
          ? DriverShipmentDestination.fromJson(
              Map<String, dynamic>.from(rawDestination),
            )
          : null,
      items: rawItems is List
          ? rawItems
                .whereType<Map>()
                .map(
                  (item) => DriverShipmentItem.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .toList(growable: false)
          : const [],
    );
  }
}
