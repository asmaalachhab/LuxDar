import 'package:dio/dio.dart';

class ApiError implements Exception {
  ApiError(this.message, {this.statusCode});
  final String message;
  final int? statusCode;

  static ApiError from(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      String? message;
      if (data is Map) {
        message = data['message']?.toString() ?? data['error']?.toString();
      } else if (data is String && data.trim().isNotEmpty) {
        message = data;
      }
      message ??= _fallback(error.response?.statusCode, error.type);
      return ApiError(message, statusCode: error.response?.statusCode);
    }
    return ApiError(error.toString());
  }

  static String _fallback(int? status, DioExceptionType type) {
    if (status == 400) return 'Données invalides. Vérifiez les champs.';
    if (status == 401) return 'Session expirée ou identifiants invalides.';
    if (status == 403) return 'Accès refusé.';
    if (status == 409) return 'Cette ressource existe déjà.';
    if (type == DioExceptionType.connectionTimeout || type == DioExceptionType.receiveTimeout) {
      return 'Serveur injoignable. Réessayez.';
    }
    return 'Une erreur est survenue. Réessayez.';
  }

  @override
  String toString() => message;
}
