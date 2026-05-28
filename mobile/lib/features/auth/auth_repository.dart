import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_error.dart';
import '../../core/network/token_storage.dart';
import '../../shared/models/user.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(apiClientProvider)),
);

class AuthRepository {
  AuthRepository(this._api);
  final ApiClient _api;

  Future<AppUser> login({required String email, required String password}) async {
    try {
      final r = await _api.dio.post('/auth/login', data: {'email': email, 'password': password});
      await TokenStorage.instance.save(
        access: r.data['accessToken'] as String,
        refresh: r.data['refreshToken'] as String,
      );
      return AppUser.fromJson(Map<String, dynamic>.from(r.data['user']));
    } catch (e) {
      throw ApiError.from(e);
    }
  }

  Future<AppUser> register({
    required String email,
    required String password,
    String? firstName,
    String? lastName,
    String? phone,
    String role = 'client',
  }) async {
    try {
      final r = await _api.dio.post('/auth/register', data: {
        'email': email,
        'password': password,
        'firstName': firstName,
        'lastName': lastName,
        'phone': phone?.isEmpty == true ? null : phone,
        'role': role,
      });
      await TokenStorage.instance.save(
        access: r.data['accessToken'] as String,
        refresh: r.data['refreshToken'] as String,
      );
      return AppUser.fromJson(Map<String, dynamic>.from(r.data['user']));
    } catch (e) {
      throw ApiError.from(e);
    }
  }

  Future<void> logout() async {
    final refresh = await TokenStorage.instance.getRefresh();
    try {
      await _api.dio.post('/auth/logout', data: {'refreshToken': refresh});
    } catch (_) {}
    await TokenStorage.instance.clear();
  }

  Future<AppUser?> me() async {
    final token = await TokenStorage.instance.getAccess();
    if (token == null) return null;
    try {
      final r = await _api.dio.get('/auth/me');
      return AppUser.fromJson(Map<String, dynamic>.from(r.data['user']));
    } catch (_) {
      return null;
    }
  }

  Future<void> refreshSession() async {
    final refresh = await TokenStorage.instance.getRefresh();
    if (refresh == null) throw ApiError('Session expirée. Reconnectez-vous.', statusCode: 401);
    try {
      final r = await _api.dio.post('/auth/refresh', data: {'refreshToken': refresh});
      await TokenStorage.instance.save(
        access: r.data['accessToken'] as String,
        refresh: r.data['refreshToken'] as String,
      );
    } catch (e) {
      await TokenStorage.instance.clear();
      throw ApiError.from(e);
    }
  }

  Future<void> forgotPassword(String email) async {
    try {
      await _api.dio.post('/auth/forgot-password', data: {'email': email});
    } catch (e) {
      throw ApiError.from(e);
    }
  }

  Future<void> resetPassword({required String email, required String code, required String password}) async {
    try {
      await _api.dio.post('/auth/reset-password', data: {'email': email, 'code': code, 'password': password});
    } catch (e) {
      throw ApiError.from(e);
    }
  }

  Future<void> sendEmailOtp() async {
    try {
      await _api.dio.post('/auth/email/send-otp');
    } catch (e) {
      throw ApiError.from(e);
    }
  }

  Future<AppUser> verifyEmail(String code) async {
    try {
      await _api.dio.post('/auth/verify-email', data: {'code': code});
      final r = await _api.dio.get('/auth/me');
      return AppUser.fromJson(Map<String, dynamic>.from(r.data['user']));
    } catch (e) {
      throw ApiError.from(e);
    }
  }
}
