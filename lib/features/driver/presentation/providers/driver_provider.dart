import 'package:flutter/foundation.dart';

import '../../data/sources/driver_shipment_api.dart';
import '../../domain/entities/driver_shipment.dart';

class DriverProvider extends ChangeNotifier {
  final DriverShipmentApi _api;

  DriverProvider({DriverShipmentApi? api}) : _api = api ?? DriverShipmentApi();

  List<DriverShipment> _shipments = const [];
  bool _isLoading = false;
  String? _errorMessage;

  List<DriverShipment> get shipments => _shipments;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadAssignedShipments() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _shipments = await _api.getAssignedShipments();
    } catch (error) {
      _errorMessage = error.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> startDelivery(int shipmentId) => _api.startDelivery(shipmentId);

  Future<void> publishLocation({
    required int shipmentId,
    required double latitude,
    required double longitude,
    required double accuracyMeters,
    required DateTime capturedAt,
  }) => _api.publishLocation(
    shipmentId: shipmentId,
    latitude: latitude,
    longitude: longitude,
    accuracyMeters: accuracyMeters,
    capturedAt: capturedAt,
  );

  Future<void> stopSharing(int shipmentId) => _api.stopSharing(shipmentId);
}
