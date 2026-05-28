import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_constants.dart';

class TokenStorage {
  TokenStorage._();
  static final TokenStorage instance = TokenStorage._();

  Future<String?> getAccess() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(AppConstants.kAccessToken);
  }

  Future<String?> getRefresh() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(AppConstants.kRefreshToken);
  }

  Future<void> save({required String access, required String refresh}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.kAccessToken, access);
    await prefs.setString(AppConstants.kRefreshToken, refresh);
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConstants.kAccessToken);
    await prefs.remove(AppConstants.kRefreshToken);
  }
}
