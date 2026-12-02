class ShipmentGpsLocation {
  final double latitude;
  final double longitude;
  final double? accuracyMeters;
  final DateTime? capturedAt;
  final DateTime? receivedAt;
  final String? source;

  const ShipmentGpsLocation({
    required this.latitude,
    required this.longitude,
    this.accuracyMeters,
    this.capturedAt,
    this.receivedAt,
    this.source,
  });

  factory ShipmentGpsLocation.fromJson(Map<String, dynamic> json) {
    return ShipmentGpsLocation(
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      accuracyMeters: (json['accuracy_meters'] as num?)?.toDouble(),
      capturedAt: DateTime.tryParse(json['captured_at'] as String? ?? ''),
      receivedAt: DateTime.tryParse(json['received_at'] as String? ?? ''),
      source: json['source'] as String?,
    );
  }
}

class ShipmentGpsDestination {
  final double latitude;
  final double longitude;
  final String? label;

  const ShipmentGpsDestination({
    required this.latitude,
    required this.longitude,
    this.label,
  });

  factory ShipmentGpsDestination.fromJson(Map<String, dynamic> json) {
    return ShipmentGpsDestination(
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      label: json['label'] as String?,
    );
  }
}

class ShipmentGpsTracking {
  final int shipmentId;
  final String status;
  final String gpsState;
  final bool gpsAvailable;
  final ShipmentGpsLocation? location;
  final ShipmentGpsDestination? destination;
  final DateTime? capturedAt;
  final int refreshIntervalSeconds;
  final DateTime? estimatedDeliveryAt;

  const ShipmentGpsTracking({
    required this.shipmentId,
    required this.status,
    required this.gpsState,
    required this.gpsAvailable,
    this.location,
    this.destination,
    this.capturedAt,
    required this.refreshIntervalSeconds,
    this.estimatedDeliveryAt,
  });

  bool get isLive => gpsState == 'live' && gpsAvailable && location != null;

  bool get shouldRefresh =>
      status == 'out_for_delivery' &&
      gpsState != 'terminal' &&
      refreshIntervalSeconds > 0;

  factory ShipmentGpsTracking.fromJson(Map<String, dynamic> json) {
    final rawLocation = json['location'];
    final rawDestination = json['destination'];
    return ShipmentGpsTracking(
      shipmentId: (json['shipment_id'] as num).toInt(),
      status: json['status'] as String? ?? 'pending',
      gpsState: json['gps_state'] as String? ?? 'unavailable',
      gpsAvailable: json['gps_available'] as bool? ?? false,
      location: rawLocation is Map
          ? ShipmentGpsLocation.fromJson(Map<String, dynamic>.from(rawLocation))
          : null,
      destination: rawDestination is Map
          ? ShipmentGpsDestination.fromJson(
              Map<String, dynamic>.from(rawDestination),
            )
          : null,
      capturedAt: DateTime.tryParse(json['captured_at'] as String? ?? ''),
      refreshIntervalSeconds:
          (json['refresh_interval_seconds'] as num?)?.toInt() ?? 30,
      estimatedDeliveryAt: DateTime.tryParse(
        json['estimated_delivery_at'] as String? ?? '',
      ),
    );
  }
}
