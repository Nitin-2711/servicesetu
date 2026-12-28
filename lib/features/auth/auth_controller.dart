import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_models.dart';
import 'auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => const UnconfiguredAuthRepository(),
);

enum AuthStatus { initial, loading, unauthenticated, authenticated }

class AuthState {
  const AuthState({this.status = AuthStatus.initial, this.session, this.error});

  final AuthStatus status;
  final AuthSession? session;
  final String? error;

  bool get isAuthenticated =>
      status == AuthStatus.authenticated && session != null;

  AuthState copyWith({
    AuthStatus? status,
    AuthSession? session,
    bool clearSession = false,
    String? error,
    bool clearError = false,
  }) => AuthState(
    status: status ?? this.status,
    session: clearSession ? null : session ?? this.session,
    error: clearError ? null : error ?? this.error,
  );
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

class AuthController extends Notifier<AuthState> {
  AuthRepository get _repo => ref.read(authRepositoryProvider);

  @override
  AuthState build() => const AuthState();

  Future<void> restore() async {
    state = state.copyWith(status: AuthStatus.loading, clearError: true);
    try {
      final session = await _repo.restoreSession();
      if (session == null) {
        state = const AuthState(status: AuthStatus.unauthenticated);
      } else {
        state = AuthState(
          status: AuthStatus.authenticated,
          session: _normalizeActiveTenant(session),
        );
      }
    } catch (e) {
      state = AuthState(
        status: AuthStatus.unauthenticated,
        error: e.toString(),
      );
    }
  }

  Future<bool> signIn({required String email, required String password}) async {
    final trimmedEmail = email.trim();
    if (!trimmedEmail.contains('@') || password.length < 8) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        error: 'Enter a valid email and a password of at least 8 characters.',
      );
      return false;
    }
    state = state.copyWith(status: AuthStatus.loading, clearError: true);
    try {
      final session = await _repo.signInWithPassword(
        email: trimmedEmail,
        password: password,
      );
      state = AuthState(
        status: AuthStatus.authenticated,
        session: _normalizeActiveTenant(session),
      );
      return true;
    } catch (e) {
      state = AuthState(
        status: AuthStatus.unauthenticated,
        error: e.toString(),
      );
      return false;
    }
  }

  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async {
    final trimmedEmail = email.trim();
    final trimmedName = fullName.trim();
    if (trimmedName.isEmpty ||
        !trimmedEmail.contains('@') ||
        password.length < 8) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        error: 'Enter your name, a valid email, and a password of at least 8 characters.',
      );
      return false;
    }
    state = state.copyWith(status: AuthStatus.loading, clearError: true);
    try {
      final session = await _repo.signUpWithPassword(
        email: trimmedEmail,
        password: password,
        fullName: trimmedName,
      );
      state = AuthState(
        status: AuthStatus.authenticated,
        session: _normalizeActiveTenant(session),
      );
      return true;
    } catch (e) {
      state = AuthState(
        status: AuthStatus.unauthenticated,
        error: e.toString(),
      );
      return false;
    }
  }

  void selectBusiness(String businessId) {
    final session = state.session;
    if (session == null) return;
    final allowed = session.activeMemberships.any(
      (m) => m.businessId == businessId,
    );
    if (!allowed) {
      throw const AuthException(
        'You do not have an active membership for this business.',
      );
    }
    state = state.copyWith(
      session: session.copyWith(activeBusinessId: businessId),
      clearError: true,
    );
  }

  Future<void> signOut() async {
    state = state.copyWith(status: AuthStatus.loading, clearError: true);
    try {
      await _repo.signOut();
    } finally {
      state = const AuthState(status: AuthStatus.unauthenticated);
    }
  }

  AuthSession _normalizeActiveTenant(AuthSession session) {
    final active = session.activeMemberships;
    if (active.isEmpty) {
      return session.copyWith(activeBusinessId: null);
    }
    final keepCurrent =
        session.activeBusinessId != null &&
        active.any((m) => m.businessId == session.activeBusinessId);
    return session.copyWith(
      activeBusinessId: keepCurrent
          ? session.activeBusinessId
          : active.first.businessId,
    );
  }
}
