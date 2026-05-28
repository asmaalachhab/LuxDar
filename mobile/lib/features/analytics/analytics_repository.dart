import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';

final analyticsRepositoryProvider = Provider<AnalyticsRepository>((ref) {
  return AnalyticsRepository(ref.watch(apiClientProvider));
});

class AnalyticsRepository {
  AnalyticsRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<Map<String, dynamic>> dashboard() async {
    final r = await _apiClient.dio.get('/analytics/dashboard');
    return Map<String, dynamic>.from(r.data['data'] as Map);
  }

  Future<Map<String, dynamic>> overview() async {
    final r = await _apiClient.dio.get('/analytics/overview');
    return Map<String, dynamic>.from(r.data['data'] as Map);
  }

  Future<List<dynamic>> trends({int days = 30}) async {
    final r = await _apiClient.dio.get(
      '/analytics/trends',
      queryParameters: {'days': days},
    );
    return r.data['data'] as List;
  }

  Future<List<dynamic>> heatmap() async {
    final r = await _apiClient.dio.get('/analytics/heatmap');
    return r.data['data'] as List;
  }

  Future<List<dynamic>> topProperties() async {
    final r = await _apiClient.dio.get('/analytics/top-properties');
    return r.data['data'] as List;
  }

  Future<List<dynamic>> cities() async {
    final r = await _apiClient.dio.get('/analytics/cities');
    return r.data['data'] as List;
  }

  Future<void> trackPropertyView(
      String propertyId, {
        String source = 'mobile',
      }) async {
    try {
      await _apiClient.dio.post(
        '/analytics/properties/$propertyId/view',
        data: {'source': source},
      );
    } catch (_) {
      // En mode invité/non connecté, l'API peut retourner 401.
      // On ignore cette erreur pour ne pas bloquer l'affichage du bien.
    }
  }
}