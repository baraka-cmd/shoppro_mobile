import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../../domain/entities/driver_shipment.dart';

class DriverShipmentApi {
  final Dio _dio = ApiClient().dio;

  Future<List<DriverShipment>> getAssignedShipments() async {
    try {
      final response = await _dio.get('/driver/shipments');
      if (response.statusCode != 200 || response.data['success'] != true) {
        throw StateError('Impossible de charger les colis affectés.');
      }

      final data = response.data['data'];
      if (data is! List) {
        throw const FormatException('Réponse de colis livreur invalide.');
      }

      return data
          .whereType<Map>()
          .map(
            (shipment) =>
                DriverShipment.fromJson(Map<String, dynamic>.from(shipment)),
          )
          .toList(growable: false);
    } on DioException catch (error) {
      throw _apiError(error, 'Impossible de charger les colis affectés.');
    }
  }

  Future<void> startDelivery(int shipmentId) async {
    try {
      final response = await _dio.post(
        '/driver/shipments/$shipmentId/start-delivery',
      );
      if (response.data['success'] != true) {
        throw StateError('Impossible de démarrer cette livraison.');
      }
    } on DioException catch (error) {
      throw _apiError(error, 'Impossible de démarrer cette livraison.');
    }
  }

  Future<void> publishLocation({
    required int shipmentId,
    required double latitude,
    required double longitude,
    required double accuracyMeters,
    required DateTime capturedAt,
  }) async {
    try {
      final response = await _dio.post(
        '/driver/shipments/$shipmentId/location',
        data: {
          'latitude': latitude,
          'longitude': longitude,
          'accuracy_meters': accuracyMeters,
          'captured_at': capturedAt.toUtc().toIso8601String(),
        },
      );
      if (response.statusCode != 202 || response.data['success'] != true) {
        throw StateError('Le serveur n’a pas accepté la position GPS.');
      }
    } on DioException catch (error) {
      throw _apiError(error, 'Impossible de transmettre la position GPS.');
    }
  }

  Future<void> stopSharing(int shipmentId) async {
    try {
      final response = await _dio.post(
        '/driver/shipments/$shipmentId/stop-sharing',
      );
      if (response.data['success'] != true) {
        throw StateError('Impossible d’arrêter le partage GPS.');
      }
    } on DioException catch (error) {
      throw _apiError(error, 'Impossible d’arrêter le partage GPS.');
    }
  }

  Exception _apiError(DioException error, String fallback) {
    final responseData = error.response?.data;
    final message = responseData is Map
        ? responseData['message']?.toString()
        : null;
    return Exception(message?.isNotEmpty == true ? message : fallback);
  }
}
