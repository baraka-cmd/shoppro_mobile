import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';

class AdminMarketplaceReportApi {
  AdminMarketplaceReportApi({Dio? dio}) : _dio = dio ?? ApiClient().dio;

  final Dio _dio;

  Future<Map<String, dynamic>> getReport({
    required String report,
    required DateTime startDate,
    required DateTime endDate,
    int page = 1,
  }) async {
    const supportedReports = {'sellers', 'products', 'customers', 'operations'};
    if (!supportedReports.contains(report)) {
      throw ArgumentError.value(
        report,
        'report',
        'Rapport non pris en charge.',
      );
    }

    final response = await _dio.get(
      '/admin/reports/$report',
      queryParameters: {
        'start_date': _formatDate(startDate),
        'end_date': _formatDate(endDate),
        'per_page': 100,
        'page': page,
      },
    );
    final root = _asMap(response.data, 'Réponse de rapport invalide.');
    final data = root['data'];
    if (root['success'] != true || data is! Map) {
      throw const FormatException('Les données du rapport sont invalides.');
    }
    return Map<String, dynamic>.from(data);
  }

  String _formatDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  Map<String, dynamic> _asMap(Object? value, String message) {
    if (value is Map) return Map<String, dynamic>.from(value);
    throw FormatException(message);
  }
}
