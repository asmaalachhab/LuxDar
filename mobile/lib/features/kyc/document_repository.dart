import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';

final documentRepositoryProvider = Provider<DocumentRepository>(
  (ref) => DocumentRepository(ref.watch(apiClientProvider)),
);

final myDocumentsProvider = FutureProvider<List<dynamic>>((ref) async {
  try {
    final r = await ref.watch(apiClientProvider).dio.get('/documents');
    return r.data['data'] as List;
  } catch (_) { return []; }
});

final kycStatusProvider = FutureProvider<Map<String, dynamic>?>((ref) async {
  try {
    final r = await ref.watch(apiClientProvider).dio.get('/documents/kyc/status');
    return Map<String, dynamic>.from(r.data['data']);
  } catch (_) { return null; }
});

class DocumentRepository {
  DocumentRepository(this._api);
  final ApiClient _api;

  Future<Map<String, dynamic>> upload({
    required String kind,
    required String filePath,
    String? fileName,
    String relatedType = 'user',
    String? relatedId,
  }) async {
    final form = FormData.fromMap({
      'kind': kind,
      'relatedType': relatedType,
      if (relatedId != null) 'relatedId': relatedId,
      'file': await MultipartFile.fromFile(filePath, filename: fileName),
    });
    final r = await _api.dio.post('/documents', data: form);
    return Map<String, dynamic>.from(r.data['data']);
  }

  Future<void> delete(String id) async {
    await _api.dio.delete('/documents/$id');
  }

  Future<Map<String, dynamic>> submitKyc({String? note}) async {
    final r = await _api.dio.post('/documents/kyc/submit', data: {
      if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
    });
    return Map<String, dynamic>.from(r.data['data']);
  }
}
