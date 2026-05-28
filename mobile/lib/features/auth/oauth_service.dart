import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../core/network/api_client.dart';
import '../../core/network/token_storage.dart';
import '../../shared/models/user.dart';

final oauthServiceProvider = Provider<OAuthService>(
  (ref) => OAuthService(ref.watch(apiClientProvider)),
);

class OAuthService {
  OAuthService(this._api);
  final ApiClient _api;

  final _google = GoogleSignIn(scopes: ['email', 'profile']);

  Future<AppUser?> signInWithGoogle({String role = 'client'}) async {
    final account = await _google.signIn();
    if (account == null) return null;
    final auth = await account.authentication;
    final idToken = auth.idToken;
    if (idToken == null) throw Exception('idToken Google manquant');
    final r = await _api.dio.post('/auth/oauth/google', data: {
      'idToken': idToken,
      'role': role,
    });
    await TokenStorage.instance.save(
      access: r.data['accessToken'] as String,
      refresh: r.data['refreshToken'] as String,
    );
    return AppUser.fromJson(Map<String, dynamic>.from(r.data['user']));
  }

  Future<AppUser?> signInWithApple({String role = 'client'}) async {
    if (!Platform.isIOS && !Platform.isMacOS) {
      throw UnsupportedError('Apple Sign-In disponible uniquement sur iOS/macOS.');
    }
    final cred = await SignInWithApple.getAppleIDCredential(
      scopes: [AppleIDAuthorizationScopes.email, AppleIDAuthorizationScopes.fullName],
    );
    final idToken = cred.identityToken;
    if (idToken == null) throw Exception('idToken Apple manquant');
    final r = await _api.dio.post('/auth/oauth/apple', data: {
      'idToken': idToken,
      'role': role,
    });
    await TokenStorage.instance.save(
      access: r.data['accessToken'] as String,
      refresh: r.data['refreshToken'] as String,
    );
    return AppUser.fromJson(Map<String, dynamic>.from(r.data['user']));
  }

  Future<void> signOutAll() async {
    try { await _google.signOut(); } catch (_) {}
    await TokenStorage.instance.clear();
  }
}
