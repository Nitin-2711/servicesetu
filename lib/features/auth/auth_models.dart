import '../../shared/domain/models.dart';

class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    this.fullName = '',
    this.isPlatformAdmin = false,
  });

  final String id;
  final String email;
  final String fullName;
  final bool isPlatformAdmin;
}

class TenantMembership {
  const TenantMembership({
    required this.businessId,
    required this.businessName,
    required this.businessSlug,
    required this.role,
    this.active = true,
  });

  final String businessId;
  final String businessName;
  final String businessSlug;
  final DemoRole role;
  final bool active;
}

class AuthSession {
  const AuthSession({
    required this.user,
    required this.memberships,
    this.activeBusinessId,
  });

  final AuthUser user;
  final List<TenantMembership> memberships;
  final String? activeBusinessId;

  List<TenantMembership> get activeMemberships =>
      memberships.where((m) => m.active).toList(growable: false);

  TenantMembership? get activeMembership {
    if (activeBusinessId == null) return null;
    for (final m in activeMemberships) {
      if (m.businessId == activeBusinessId) return m;
    }
    return null;
  }

  AuthSession copyWith({
    AuthUser? user,
    List<TenantMembership>? memberships,
    String? activeBusinessId,
  }) => AuthSession(
    user: user ?? this.user,
    memberships: memberships ?? this.memberships,
    activeBusinessId: activeBusinessId ?? this.activeBusinessId,
  );
}

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}
