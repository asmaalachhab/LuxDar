import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';

final contractRepositoryProvider = Provider<ContractRepository>(
  (ref) => ContractRepository(ref.watch(apiClientProvider)),
);

final myContractsProvider = FutureProvider<List<dynamic>>((ref) async {
  try {
    final r = await ref.watch(apiClientProvider).dio.get('/contracts/mine');
    return r.data['data'] as List;
  } catch (_) {
    return [];
  }
});

class ContractRepository {
  ContractRepository(this._api);
  final ApiClient _api;

  Future<Map<String, dynamic>> signBooking({
    required String bookingId,
    required String signatureName,
  }) async {
    final r = await _api.dio.post('/contracts/booking', data: {
      'bookingId': bookingId,
      'signatureName': signatureName,
    });
    return Map<String, dynamic>.from(r.data['data']);
  }

  Future<Map<String, dynamic>> signLongRental({
    required String propertyId,
    required num monthlyRent,
    num? deposit,
    required String signatureName,
  }) async {
    final r = await _api.dio.post('/contracts/long-rental', data: {
      'propertyId': propertyId,
      'monthlyRent': monthlyRent,
      if (deposit != null) 'deposit': deposit,
      'signatureName': signatureName,
    });
    return Map<String, dynamic>.from(r.data['data']);
  }

  Future<Map<String, dynamic>> verify(String code) async {
    final r = await _api.dio.get('/contracts/verify/$code');
    return Map<String, dynamic>.from(r.data['data']);
  }
}
