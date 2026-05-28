import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';

final bookingRepositoryProvider = Provider<BookingRepository>(
  (ref) => BookingRepository(ref.watch(apiClientProvider)),
);

class BookingRepository {
  BookingRepository(this._api);
  final ApiClient _api;

  Future<Map<String, dynamic>> calendar(String propertyId) async {
    final r = await _api.dio.get('/bookings/properties/$propertyId/calendar');
    return Map<String, dynamic>.from(r.data['data']);
  }

  Future<Map<String, dynamic>> quote(String propertyId, {
    required DateTime checkIn,
    required DateTime checkOut,
    int guests = 1,
  }) async {
    final r = await _api.dio.post('/bookings/properties/$propertyId/quote', data: {
      'checkIn': checkIn.toIso8601String().substring(0, 10),
      'checkOut': checkOut.toIso8601String().substring(0, 10),
      'guests': guests,
    });
    return Map<String, dynamic>.from(r.data['data']);
  }

  Future<Map<String, dynamic>> availability(String propertyId, {
    required DateTime checkIn,
    required DateTime checkOut,
    int guests = 1,
  }) async {
    final r = await _api.dio.get('/bookings/properties/$propertyId/availability', queryParameters: {
      'checkIn': checkIn.toIso8601String().substring(0, 10),
      'checkOut': checkOut.toIso8601String().substring(0, 10),
      'guests': guests,
    });
    return Map<String, dynamic>.from(r.data['data']);
  }

  Future<Map<String, dynamic>> book(String propertyId, {
    required DateTime checkIn,
    required DateTime checkOut,
    int guests = 1,
    String? notes,
    String mode = 'instant',
  }) async {
    final r = await _api.dio.post('/bookings/properties/$propertyId/book', data: {
      'checkIn': checkIn.toIso8601String().substring(0, 10),
      'checkOut': checkOut.toIso8601String().substring(0, 10),
      'guests': guests,
      'notes': notes,
      'mode': mode,
    });
    return Map<String, dynamic>.from(r.data['data']);
  }

  Future<List<dynamic>> mine() async {
    final r = await _api.dio.get('/bookings/me');
    return r.data['data'] as List;
  }

  Future<void> cancel(String bookingId) async {
    await _api.dio.post('/bookings/$bookingId/cancel');
  }
}
