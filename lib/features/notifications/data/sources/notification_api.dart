import 'package:dio/dio.dart';
import '../../../../core/network/api_client.dart';
import '../models/app_notification_model.dart';

class NotificationApi {
  final Dio _dio;

  NotificationApi({Dio? dio}) : _dio = dio ?? ApiClient().dio;

  Future<List<AppNotificationModel>> getNotifications() async {
    final response = await _dio.get('/notifications');
    final body = _body(response);
    final data = body['data'];
    if (data is! List) {
      throw const FormatException('Réponse de notifications invalide.');
    }

    return data
        .whereType<Map>()
        .map(
          (entry) => AppNotificationModel.fromJson({
            ...Map<String, dynamic>.from(entry),
            'is_server_notification': true,
          }),
        )
        .toList(growable: false);
  }

  Future<void> markAsRead(int id) => _post('/notifications/$id/read');

  Future<void> markAsUnread(int id) => _post('/notifications/$id/unread');

  Future<void> markAllAsRead() => _post('/notifications/mark-all-read');

  Future<void> remove(int id) => _delete('/notifications/$id');

  Future<void> restore(int id) => _post('/notifications/$id/restore');

  Future<void> clearAll() => _delete('/notifications');

  Future<void> _post(String path) async {
    _body(await _dio.post(path));
  }

  Future<void> _delete(String path) async {
    _body(await _dio.delete(path));
  }

  Map<String, dynamic> _body(Response<dynamic> response) {
    if (response.data is! Map) {
      throw const FormatException('Réponse de notifications invalide.');
    }
    final body = Map<String, dynamic>.from(response.data as Map);
    if (body['success'] != true) {
      throw Exception(
        body['message']?.toString() ?? 'Action sur la notification impossible.',
      );
    }
    return body;
  }
}
