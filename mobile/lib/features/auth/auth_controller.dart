import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_error.dart';
import '../../shared/models/user.dart';
import 'auth_repository.dart';

class AuthState {
  AuthState({this.user, this.loading = false, this.error});
  final AppUser? user;
  final bool loading;
  final String? error;

  bool get isAuthenticated => user != null;
  bool get needsEmailVerification => user != null && !user!.emailVerified;

  AuthState copy({AppUser? user, bool? loading, String? error, bool clearUser = false}) =>
      AuthState(
        user: clearUser ? null : (user ?? this.user),
        loading: loading ?? this.loading,
        error: error,
      );
}

final authControllerProvider = StateNotifierProvider<AuthController, AuthState>(
  (ref) => AuthController(ref.watch(authRepositoryProvider))..bootstrap(),
);

class AuthController extends StateNotifier<AuthState> {
  AuthController(this._repo) : super(AuthState());
  final AuthRepository _repo;

  Future<void> bootstrap() async {
    state = state.copy(loading: true);
    final u = await _repo.me();
    state = AuthState(user: u, loading: false);
  }

  Future<bool> login(String email, String password) async {
    state = state.copy(loading: true, error: null);
    try {
      final u = await _repo.login(email: email, password: password);
      state = AuthState(user: u);
      return true;
    } catch (e) {
      state = AuthState(error: _msg(e));
      return false;
    }
  }

  Future<bool> register({
    required String email,
    required String password,
    String? firstName,
    String? lastName,
    String? phone,
    String role = 'client',
  }) async {
    state = state.copy(loading: true, error: null);
    try {
      final u = await _repo.register(
        email: email, password: password,
        firstName: firstName, lastName: lastName, phone: phone, role: role,
      );
      state = AuthState(user: u);
      return true;
    } catch (e) {
      state = AuthState(error: _msg(e));
      return false;
    }
  }

  Future<bool> sendEmailOtp() async {
    state = state.copy(loading: true, error: null);
    try {
      await _repo.sendEmailOtp();
      state = state.copy(loading: false, error: null);
      return true;
    } catch (e) {
      state = state.copy(loading: false, error: _msg(e));
      return false;
    }
  }

  Future<bool> verifyEmail(String code) async {
    state = state.copy(loading: true, error: null);
    try {
      final u = await _repo.verifyEmail(code);
      state = AuthState(user: u);
      return true;
    } catch (e) {
      state = state.copy(loading: false, error: _msg(e));
      return false;
    }
  }

  Future<void> logout() async {
    await _repo.logout();
    state = AuthState();
  }

  void clearSession() {
    state = AuthState();
  }

  String _msg(Object e) {
    if (e is ApiError) return e.message;
    final s = e.toString();
    if (s.contains('401')) return 'Email ou mot de passe incorrect.';
    if (s.contains('409')) return 'Un compte existe déjà avec cet email.';
    if (s.contains('SocketException') || s.contains('Connection')) {
      return 'Impossible de joindre le serveur. Vérifiez votre connexion.';
    }
    return 'Une erreur est survenue. Réessayez.';
  }
}
