import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';

final paymentRepositoryProvider = Provider<PaymentRepository>(
  (ref) => PaymentRepository(ref.watch(apiClientProvider)),
);

final myPaymentsProvider = FutureProvider<List<dynamic>>((ref) async {
  try {
    final r = await ref.watch(apiClientProvider).dio.get('/payments/me');
    return r.data['data'] as List;
  } catch (_) {
    return [];
  }
});

final myInvoicesProvider = FutureProvider<List<dynamic>>((ref) async {
  try {
    final r = await ref.watch(apiClientProvider).dio.get('/payments/invoices');
    return r.data['data'] as List;
  } catch (_) {
    return [];
  }
});

class PaymentRepository {
  PaymentRepository(this._api);
  final ApiClient _api;

  Future<Map<String, dynamic>> createIntent({
    required String bookingId,
    String provider = 'stripe',
  }) async {
    final r = await _api.dio.post(
      '/payments/intent',
      data: {'bookingId': bookingId, 'provider': provider},
    );
    return Map<String, dynamic>.from(r.data['data']);
  }

  Future<Map<String, dynamic>> confirm({
    required String paymentId,
    String? cardNumber,
    String? stripePaymentIntentId,
  }) async {
    final r = await _api.dio.post(
      '/payments/confirm',
      data: {
        'paymentId': paymentId,
        if (cardNumber != null) 'cardNumber': cardNumber,
        if (stripePaymentIntentId != null) 'stripePaymentIntentId': stripePaymentIntentId,
      },
    );
    return Map<String, dynamic>.from(r.data['data']);
  }

  Future<Map<String, dynamic>> receipt(String paymentId) async {
    final r = await _api.dio.get('/payments/$paymentId/receipt');
    return Map<String, dynamic>.from(r.data['data']);
  }
}
