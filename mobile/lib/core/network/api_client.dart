import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/auth_controller.dart';
import '../constants/app_constants.dart';
import 'token_storage.dart';

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient(ref));

class ApiClient {
  ApiClient(this.ref) {
    _dio = Dio(BaseOptions(
      baseUrl: AppConstants.apiBaseUrl,
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 20),
      headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
    ));
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await TokenStorage.instance.getAccess();
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (e, handler) async {
        // 401 -> tenter un refresh une fois
        if (e.response?.statusCode == 401 && !(e.requestOptions.extra['_retry'] == true)) {
          final refresh = await TokenStorage.instance.getRefresh();
          if (refresh != null) {
            try {
              final r = await Dio(BaseOptions(baseUrl: AppConstants.apiBaseUrl))
                  .post('/auth/refresh', data: {'refreshToken': refresh});
              final newAccess = r.data['accessToken'] as String;
              final newRefresh = (r.data['refreshToken'] as String?) ?? refresh;
              await TokenStorage.instance.save(access: newAccess, refresh: newRefresh);
              final retryOpts = e.requestOptions;
              retryOpts.extra['_retry'] = true;
              retryOpts.headers['Authorization'] = 'Bearer $newAccess';
              final response = await _dio.fetch(retryOpts);
              return handler.resolve(response);
            } catch (err) {
              if (err is DioException && 
                  (err.response?.statusCode == 401 || err.response?.statusCode == 403 || err.response?.statusCode == 400)) {
                await TokenStorage.instance.clear();
                ref.read(authControllerProvider.notifier).clearSession();
              }
            }
          }
        }
        handler.next(e);
      },
    ));
  }

  final Ref ref;
  late final Dio _dio;
  Dio get dio => _dio;
}
