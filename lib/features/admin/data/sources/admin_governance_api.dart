import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';

class AdminGovernanceApi {
  AdminGovernanceApi({Dio? dio}) : _dio = dio ?? ApiClient().dio;

  final Dio _dio;

  Future<List<Map<String, dynamic>>> getAuditLogs(
    String section, {
    Map<String, dynamic>? filters,
  }) async {
    final response = await _dio.get(
      '/admin/audit/$section',
      queryParameters: filters,
    );
    final root = _map(response.data);
    final data = root['data'];
    if (section == 'technical' && data is Map) {
      final jobs = data['failed_jobs'];
      return [
        if (jobs is List)
          ...jobs.whereType<Map>().map(
            (job) => {
              ...Map<String, dynamic>.from(job),
              'event_type': 'failed_job',
              'description': 'Échec d’un traitement en arrière-plan',
            },
          ),
        {
          'event_type': 'notification_delivery_failures',
          'description':
              'Échecs de livraison des notifications : ${data['notification_delivery_failures'] ?? 0}',
          'created_at': data['captured_at'],
        },
      ];
    }
    if (data is Map && data['data'] is List) {
      return _list(data['data']);
    }
    if (data is List) return _list(data);
    return const [];
  }

  Future<List<int>> exportAuditLogs() async {
    final response = await _dio.get<List<int>>(
      '/admin/audit/logs/export',
      options: Options(responseType: ResponseType.bytes),
    );
    final bytes = response.data;
    if (bytes == null || bytes.isEmpty) {
      throw const FormatException('L’export ne contient aucune donnée.');
    }
    return bytes;
  }

  Future<List<Map<String, dynamic>>> getLegalDocuments() async =>
      _listData((await _dio.get('/admin/legal-documents')).data);

  Future<List<Map<String, dynamic>>> getLegalVersions(int id) async =>
      _listData((await _dio.get('/admin/legal-documents/$id/versions')).data);

  Future<void> saveLegalDocument({
    int? id,
    required String title,
    required String slug,
    required String type,
    required String content,
    required String version,
  }) async {
    final payload = {
      'title': title,
      'slug': slug,
      'type': type,
      'content': content,
      'version': version,
    };
    if (id == null) {
      await _dio.post('/admin/legal-documents', data: payload);
    } else {
      await _dio.put('/admin/legal-documents/$id', data: payload);
    }
  }

  Future<void> publishLegalDocument(int id, {DateTime? effectiveAt}) async {
    await _dio.post(
      '/admin/legal-documents/$id/publish',
      data: {
        if (effectiveAt != null) 'effective_at': effectiveAt.toIso8601String(),
      },
    );
  }

  Future<void> submitLegalDocumentForReview(int id) async {
    await _dio.post('/admin/legal-documents/$id/submit-review');
  }

  Future<void> approveLegalDocument(int id) async {
    await _dio.post('/admin/legal-documents/$id/approve');
  }

  Future<void> unpublishLegalDocument(int id) async {
    await _dio.post('/admin/legal-documents/$id/unpublish');
  }

  Future<void> archiveLegalDocument(int id) async {
    await _dio.delete('/admin/legal-documents/$id');
  }

  Future<List<Map<String, dynamic>>> getFaqs() async =>
      _listData((await _dio.get('/admin/faqs')).data);

  Future<List<Map<String, dynamic>>> getFaqCategories() async =>
      _listData((await _dio.get('/admin/faq-categories')).data);

  Future<Map<String, dynamic>> getFaqStats() async =>
      _mapData((await _dio.get('/admin/faqs/stats')).data);

  Future<void> reorderFaqCategories(List<Map<String, dynamic>> items) async {
    await _dio.put('/admin/faq-categories/reorder', data: {'items': items});
  }

  Future<void> saveFaq({
    int? id,
    required int categoryId,
    required String question,
    required String answer,
    required String audience,
  }) async {
    final payload = {
      'faq_category_id': categoryId,
      'question': question,
      'answer': answer,
      'audience': audience,
    };
    if (id == null) {
      await _dio.post('/admin/faqs', data: payload);
    } else {
      await _dio.put('/admin/faqs/$id', data: payload);
    }
  }

  Future<void> saveFaqCategory({
    int? id,
    required String name,
    required String slug,
    String? icon,
    String? description,
    int? sortOrder,
  }) async {
    final payload = {
      'name': name,
      'slug': slug,
      if (icon != null) 'icon': icon,
      if (description != null) 'description': description,
      if (sortOrder != null) 'sort_order': sortOrder,
    };
    if (id == null) {
      await _dio.post('/admin/faq-categories', data: payload);
    } else {
      await _dio.put('/admin/faq-categories/$id', data: payload);
    }
  }

  Future<void> setFaqPublished(int id, bool published) async {
    await _dio.post('/admin/faqs/$id/${published ? 'publish' : 'unpublish'}');
  }

  Future<void> setFaqCategoryPublished(int id, bool published) async {
    await _dio.post(
      '/admin/faq-categories/$id/${published ? 'publish' : 'unpublish'}',
    );
  }

  Future<void> archiveFaq(int id) async {
    await _dio.delete('/admin/faqs/$id');
  }

  Future<void> archiveFaqCategory(int id) async {
    await _dio.delete('/admin/faq-categories/$id');
  }

  List<Map<String, dynamic>> _listData(dynamic response) {
    final data = _map(response)['data'];
    return _list(data is Map && data.containsKey('data') ? data['data'] : data);
  }

  List<Map<String, dynamic>> _list(dynamic data) {
    if (data is! List) {
      throw const FormatException('Format de liste API invalide.');
    }
    return data
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList(growable: false);
  }

  Map<String, dynamic> _mapData(dynamic response) =>
      _map(_map(response)['data']);

  Map<String, dynamic> _map(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    throw const FormatException('Format de réponse API invalide.');
  }
}
