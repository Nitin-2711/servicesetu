import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../core/theme/design_tokens.dart';
import '../features/auth/auth_controller.dart';
import '../features/auth/auth_repository.dart';
import '../features/auth/sign_in_page.dart';

/// Production shell gated behind [AuthRepository].
/// Never falls back to fictional demo data.
class ProductionBootstrap extends StatelessWidget {
  const ProductionBootstrap({super.key, this.authRepository});

  final AuthRepository? authRepository;

  @override
  Widget build(BuildContext context) {
    final overrides = [
      if (authRepository != null)
        authRepositoryProvider.overrideWithValue(authRepository!),
    ];
    return ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        title: 'ServiceSetu',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.build(dark: false, brand: AppTokens.lightPrimary),
        darkTheme: AppTheme.build(dark: true, brand: AppTokens.lightPrimary),
        home: const AuthGate(),
      ),
    );
  }
}

class AuthGate extends ConsumerStatefulWidget {
  const AuthGate({super.key});

  @override
  ConsumerState<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends ConsumerState<AuthGate> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(authControllerProvider.notifier).restore());
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    if (auth.status == AuthStatus.initial) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (!auth.isAuthenticated) {
      return const SignInPage();
    }
    final session = auth.session!;
    final active = session.activeMembership;
    return Scaffold(
      appBar: AppBar(
        title: const Text('ServiceSetu'),
        actions: [
          TextButton.icon(
            onPressed: () =>
                ref.read(authControllerProvider.notifier).signOut(),
            icon: const Icon(Icons.logout, size: 18),
            label: const Text('Sign out'),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: active == null
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.domain_disabled_outlined, size: 40),
                        const SizedBox(height: 16),
                        const Text(
                          'No active business membership',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Signed in as ${session.user.email}. Ask a business owner or platform administrator to assign you to a workspace.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    )
                  : Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              active.businessName,
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Signed in as ${session.user.email} · ${active.role.label}',
                            ),
                            if (session.activeMemberships.length > 1) ...[
                              const SizedBox(height: 16),
                              DropdownButtonFormField<String>(
                                isExpanded: true,
                                initialValue: active.businessId,
                                decoration: const InputDecoration(
                                  labelText: 'Active business',
                                ),
                                items: session.activeMemberships
                                    .map(
                                      (m) => DropdownMenuItem(
                                        value: m.businessId,
                                        child: Text(
                                          '${m.businessName} (${m.role.label})',
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (id) {
                                  if (id != null) {
                                    ref
                                        .read(authControllerProvider.notifier)
                                        .selectBusiness(id);
                                  }
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
