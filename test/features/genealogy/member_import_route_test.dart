import 'package:familyfund_app/core/router/app_router.dart';
import 'package:familyfund_app/core/security/rbac_models.dart';
import 'package:familyfund_app/features/auth/presentation/providers/auth_state_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the static import URL matches the member import route', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final router = container.read(appRouterProvider);
    addTearDown(router.dispose);

    final match = router.configuration.findMatch(Uri.parse('/members/import'));

    expect(match.last.route.name, 'members-import');
    expect(match.pathParameters, isEmpty);
  });

  test('a member ID still matches the member profile route', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final router = container.read(appRouterProvider);
    addTearDown(router.dispose);

    final match = router.configuration.findMatch(Uri.parse('/members/MEM-QA'));

    expect(match.last.route.name, 'member-detail');
    expect(match.pathParameters, {'memberId': 'MEM-QA'});
  });

  test('the import URL retains its existing role guard', () {
    String? redirect(SystemRole role) => resolveAppRouteRedirect(
      path: '/members/import',
      isDebugMode: false,
      auth: const AuthState(status: AuthStatus.authenticated),
      session: DualRbacSession(
        accountId: 'QA-ACCOUNT',
        memberId: 'QA-MEMBER',
        fullName: 'Test member',
        branchName: 'Test branch',
        globalRoles: {role},
      ),
    );

    expect(redirect(SystemRole.roleClanHead), isNull);
    expect(redirect(SystemRole.roleMember), '/home');
  });
}
