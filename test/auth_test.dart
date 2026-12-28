import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:servicesetu/app/production_bootstrap.dart';
import 'package:servicesetu/core/config/environment.dart';
import 'package:servicesetu/features/auth/auth_controller.dart';
import 'package:servicesetu/features/auth/auth_models.dart';
import 'package:servicesetu/features/auth/auth_repository.dart';
import 'package:servicesetu/shared/domain/models.dart';

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository();

  AuthSession? initialSession;
  bool shouldFail = false;

  @override
  Future<AuthSession?> restoreSession() async => initialSession;

  @override
  Future<AuthSession> signInWithPassword({
    required String email,
    required String password,
  }) async {
    if (shouldFail) {
      throw const AuthException('Invalid credentials.');
    }
    return _sampleSession(email);
  }

  @override
  Future<AuthSession> signUpWithPassword({
    required String email,
    required String password,
    required String fullName,
  }) async {
    return _sampleSession(email, fullName: fullName);
  }

  @override
  Future<void> signOut() async {
    initialSession = null;
  }

  AuthSession _sampleSession(String email, {String fullName = 'Test User'}) =>
      AuthSession(
        user: AuthUser(id: 'u1', email: email, fullName: fullName),
        memberships: const [
          TenantMembership(
            businessId: 'b1',
            businessName: 'Bareilly RO Care',
            businessSlug: 'bareilly-ro-care',
            role: DemoRole.owner,
          ),
          TenantMembership(
            businessId: 'b2',
            businessName: 'City AC Services',
            businessSlug: 'city-ac-services',
            role: DemoRole.technician,
          ),
          TenantMembership(
            businessId: 'b3',
            businessName: 'Inactive Shop',
            businessSlug: 'inactive-shop',
            role: DemoRole.owner,
            active: false,
          ),
        ],
      );
}

void main() {
  test(
    'Environment validates Supabase client config and rejects service_role',
    () {
      expect(
        Environment.isValidSupabaseConfig(
          url: 'https://example.supabase.co',
          anonKey: 'anon-public-key',
        ),
        isTrue,
      );
      expect(
        Environment.isValidSupabaseConfig(
          url: 'http://127.0.0.1:54321',
          anonKey: 'local-anon-key',
        ),
        isTrue,
      );
      expect(
        Environment.isValidSupabaseConfig(
          url: 'http://example.supabase.co',
          anonKey: 'anon-public-key',
        ),
        isFalse,
      );
      expect(
        Environment.isValidSupabaseConfig(
          url: 'https://example.supabase.co',
          anonKey: 'my_service_role_secret',
        ),
        isFalse,
      );
      expect(
        Environment.isValidSupabaseConfig(url: '', anonKey: 'anon-public-key'),
        isFalse,
      );
    },
  );

  test(
    'AuthController enforces validation, tenant scoping and sign out',
    () async {
      final repo = _FakeAuthRepository();
      final container = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final controller = container.read(authControllerProvider.notifier);

      expect(await controller.signIn(email: 'bad', password: '123'), isFalse);
      expect(container.read(authControllerProvider).error, isNotNull);

      expect(
        await controller.signIn(
          email: 'owner@servicesetu.test',
          password: 'password123',
        ),
        isTrue,
      );
      final state = container.read(authControllerProvider);
      expect(state.isAuthenticated, isTrue);
      expect(state.session?.activeBusinessId, 'b1');

      // Inactive or unauthorized business cannot be selected.
      expect(
        () => controller.selectBusiness('b3'),
        throwsA(isA<AuthException>()),
      );
      expect(
        () => controller.selectBusiness('unknown'),
        throwsA(isA<AuthException>()),
      );

      // Authorized active membership switch succeeds.
      controller.selectBusiness('b2');
      expect(
        container.read(authControllerProvider).session?.activeMembership?.role,
        DemoRole.technician,
      );

      await controller.signOut();
      expect(container.read(authControllerProvider).isAuthenticated, isFalse);
      expect(container.read(authControllerProvider).session, isNull);
    },
  );

  testWidgets(
    'ProductionBootstrap gates UI behind sign-in and tenant membership',
    (tester) async {
      final repo = _FakeAuthRepository();
      await tester.pumpWidget(ProductionBootstrap(authRepository: repo));
      await tester.pumpAndSettle();

      expect(find.text('Sign in'), findsWidgets);
      await tester.enterText(
        find.widgetWithText(TextField, 'Email'),
        'owner@servicesetu.test',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Password'),
        'password123',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();

      expect(find.text('Bareilly RO Care'), findsOneWidget);
      expect(find.textContaining('Owner'), findsWidgets);

      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(FilledButton, 'Sign in'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
