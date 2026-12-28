import 'auth_models.dart';

/// Contract between UI/controllers and an authentication backend (e.g. Supabase Auth).
/// Tenant scoping and role enforcement MUST happen server-side via RLS and RPCs.
abstract interface class AuthRepository {
  Future<AuthSession?> restoreSession();

  Future<AuthSession> signInWithPassword({
    required String email,
    required String password,
  });

  Future<AuthSession> signUpWithPassword({
    required String email,
    required String password,
    required String fullName,
  });

  Future<void> signOut();
}

/// Fail-closed repository used when production backend credentials are missing
/// or not yet connected.
class UnconfiguredAuthRepository implements AuthRepository {
  const UnconfiguredAuthRepository();

  @override
  Future<AuthSession?> restoreSession() async => null;

  @override
  Future<AuthSession> signInWithPassword({
    required String email,
    required String password,
  }) async {
    throw const AuthException(
      'Production authentication backend is not connected yet.',
    );
  }

  @override
  Future<AuthSession> signUpWithPassword({
    required String email,
    required String password,
    required String fullName,
  }) async {
    throw const AuthException(
      'Production authentication backend is not connected yet.',
    );
  }

  @override
  Future<void> signOut() async {}
}
