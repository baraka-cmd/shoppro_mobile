import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../models/admin_notification_campaign_model.dart';

class AdminNotificationCampaignApi {
  AdminNotificationCampaignApi({Dio? dio}) : _dio = dio ?? ApiClient().dio;

  final Dio _dio;

  Future<List<AdminNotificationCampaignModel>> getCampaigns() async {
    final response = await _dio.get(
      '/admin/notifications/campaigns',
      queryParameters: {'per_page': 50},
    );
    final root = _asMap(response.data);
    final payload = root['data'];
    final items = payload is Map ? payload['data'] : payload;
    if (items is! List) {
      throw const FormatException('Format de liste de campagnes invalide.');
    }
    return items
        .whereType<Map>()
        .map(
          (item) => AdminNotificationCampaignModel.fromJson(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList(growable: false);
  }

  Future<void> createDraft({
    required String title,
    required String body,
    required String audience,
  }) async {
    await _dio.post(
      '/admin/notifications/campaigns',
      data: {
        'title': title,
        'body': body,
        'audience': audience,
        'channels': const ['in_app'],
      },
    );
  }

  Future<void> send(int id) async {
    await _dio.post('/admin/notifications/campaigns/$id/send');
  }

  Future<void> schedule(int id, DateTime dateTime) async {
    await _dio.post(
      '/admin/notifications/campaigns/$id/schedule',
      data: {'scheduled_at': dateTime.toIso8601String()},
    );
  }

  Future<void> cancel(int id) async {
    await _dio.post('/admin/notifications/campaigns/$id/cancel');
  }

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    throw const FormatException('Format de réponse API invalide.');
  }
}
