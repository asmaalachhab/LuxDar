import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';

final visitRepositoryProvider = Provider<VisitRepository>(
  (ref) => VisitRepository(ref.watch(apiClientProvider)),
);

class VisitRepository {
  VisitRepository(this._api);
  final ApiClient _api;

  Future<Map<String, dynamic>> create({
    required String propertyId,
    required DateTime requestedAt,
    String? message,
  }) async {
    final r = await _api.dio.post('/visits', data: {
      'propertyId': propertyId,
      'requestedAt': requestedAt.toIso8601String(),
      'message': message,
    });
    return Map<String, dynamic>.from(r.data['data']);
  }

  Future<List<dynamic>> mine() async {
    final r = await _api.dio.get('/visits/me');
    return r.data['data'] as List;
  }

  Future<List<dynamic>> agentAppointments() async {
    final r = await _api.dio.get('/visits/agent/appointments');
    return r.data['data'] as List;
  }

  Future<void> cancel(String id) async {
    await _api.dio.post('/visits/$id/cancel');
  }
}
