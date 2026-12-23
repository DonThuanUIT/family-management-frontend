import 'package:familyfund_app/core/router/app_router.dart';
import 'package:familyfund_app/core/security/rbac_models.dart';
import 'package:familyfund_app/features/auth/data/models/auth_models.dart';
import 'package:familyfund_app/features/auth/presentation/providers/auth_state_provider.dart';
import 'package:familyfund_app/features/auth/presentation/screens/invite_code_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  const authed = AuthState(
    status: AuthStatus.authenticated,
    user: AuthTokenResponseDto(
      accessToken: 'jwt',
      refreshToken: 'ref',
      tokenType: 'Bearer',
      expiresIn: 3600,
      accountId: 'ACC_1',
      phoneNumber: '0900000001',
      fullName: 'User',
      roles: ['ROLE_MEMBER'],
    ),
  );

  const memberSession = DualRbacSession(
    accountId: 'ACC_MEM',
    memberId: 'MEM_1',
    fullName: 'Member',
    branchName: 'Chi 1',
    globalRoles: {SystemRole.roleMember},
  );

  const branchHeadSession = DualRbacSession(
    accountId: 'ACC_BH',
    memberId: 'MEM_BH',
    fullName: 'Branch Head',
    branchName: 'Chi 2',
    globalRoles: {SystemRole.roleBranchHead, SystemRole.roleMember},
  );

  const organizerSession = DualRbacSession(
    accountId: 'ACC_ORG',
    memberId: 'MEM_ORG',
    fullName: 'Organizer',
    branchName: 'Chi 1',
    globalRoles: {SystemRole.roleMember},
    eventRolesByEventId: {
      'EVT_1': [
        EventPermissionContext(
          eventId: 'EVT_1',
          role: EventContextualRole.organizerMember,
          eventStatus: EventLifecycleStatus.ongoing,
        ),
      ],
    },
  );

  const headOfOrgSession = DualRbacSession(
    accountId: 'ACC_HO',
    memberId: 'MEM_HO',
    fullName: 'Head of Organizer',
    branchName: 'Chi 1',
    globalRoles: {SystemRole.roleMember},
    eventRolesByEventId: {
      'EVT_1': [
        EventPermissionContext(
          eventId: 'EVT_1',
          role: EventContextualRole.headOfOrganizer,
          eventStatus: EventLifecycleStatus.ongoing,
        ),
      ],
    },
  );

  const treasurerSession = DualRbacSession(
    accountId: 'ACC_TR',
    memberId: 'MEM_TR',
    fullName: 'Event Treasurer',
    branchName: 'Chi 1',
    globalRoles: {SystemRole.roleMember},
    eventRolesByEventId: {
      'EVT_1': [
        EventPermissionContext(
          eventId: 'EVT_1',
          role: EventContextualRole.eventTreasurer,
          eventStatus: EventLifecycleStatus.ended,
        ),
      ],
    },
  );

  const clanHeadSession = DualRbacSession(
    accountId: 'ACC_CH',
    memberId: 'MEM_CH',
    fullName: 'Clan Head',
    branchName: 'Chi Gốc',
    globalRoles: {SystemRole.roleClanHead, SystemRole.roleMember},
  );

  String? redirectFor(String path, DualRbacSession session) {
    return resolveAppRouteRedirect(
      path: path,
      isDebugMode: false,
      auth: authed,
      session: session,
    );
  }

  group('S4-04: Internal event & contribution route guards', () {
    test('Blocks plain ROLE_MEMBER on all 7 protected routes and allows public member routes', () {
      expect(redirectFor('/events/EVT_1/logistics', memberSession), '/events');
      expect(redirectFor('/events/EVT_1/lock', memberSession), '/events');
      expect(redirectFor('/events/EVT_1/close', memberSession), '/events');
      expect(
        redirectFor('/events/EVT_1/settlements', memberSession),
        '/events',
      );
      expect(
        redirectFor('/events/EVT_1/advances/overdue', memberSession),
        '/events',
      );
      expect(
        redirectFor('/contributions', memberSession),
        '/contributions/my-history',
      );
      expect(
        redirectFor('/contributions/reconcile', memberSession),
        '/contributions/my-history',
      );
      expect(
        redirectFor('/bank-reconciliation', memberSession),
        '/contributions/my-history',
      );

      // Exact-match check: member personal contribution routes remain open
      expect(redirectFor('/contributions/my-history', memberSession), isNull);
      expect(redirectFor('/contributions/online', memberSession), isNull);
    });

    test(
      'Enforces scoped permissions for ROLE_BRANCH_HEAD and OrganizerMember',
      () {
        // Branch Head can access overdue advances, not contribution desk/event lock/settlements/reconcile
        expect(
          redirectFor('/events/EVT_1/advances/overdue', branchHeadSession),
          isNull,
        );
        expect(
          redirectFor('/contributions', branchHeadSession),
          '/contributions/my-history',
        );
        expect(
          redirectFor('/contributions/reconcile', branchHeadSession),
          '/contributions/my-history',
        );
        expect(redirectFor('/events/EVT_1/lock', branchHeadSession), '/events');
        expect(
          redirectFor('/events/EVT_1/logistics', branchHeadSession),
          '/events',
        );

        // OrganizerMember can view logistics, settlements, overdue on EVT_1, not lock/close or other events
        expect(
          redirectFor('/events/EVT_1/logistics', organizerSession),
          isNull,
        );
        expect(
          redirectFor('/events/EVT_1/settlements', organizerSession),
          isNull,
        );
        expect(
          redirectFor('/events/EVT_1/advances/overdue', organizerSession),
          isNull,
        );
        expect(redirectFor('/events/EVT_1/lock', organizerSession), '/events');
        expect(redirectFor('/events/EVT_1/close', organizerSession), '/events');
        expect(
          redirectFor('/events/EVT_2/logistics', organizerSession),
          '/events',
        );
      },
    );

    test('Allows HeadOfOrganizer, EventTreasurer on EVT_1 and CLAN_HEAD everywhere', () {
      for (final s in [headOfOrgSession, treasurerSession]) {
        expect(redirectFor('/events/EVT_1/logistics', s), isNull);
        expect(redirectFor('/events/EVT_1/lock', s), isNull);
        expect(redirectFor('/events/EVT_1/close', s), isNull);
        expect(redirectFor('/events/EVT_1/settlements', s), isNull);
        expect(redirectFor('/events/EVT_1/advances/overdue', s), isNull);
        expect(redirectFor('/contributions', s), isNull);
        expect(redirectFor('/contributions/reconcile', s), isNull);
        expect(redirectFor('/bank-reconciliation', s), isNull);
        // Cross-event access denied
        expect(redirectFor('/events/EVT_2/lock', s), '/events');
      }

      for (final path in [
        '/events/EVT_1/logistics',
        '/events/EVT_1/lock',
        '/events/EVT_1/close',
        '/events/EVT_1/settlements',
        '/events/EVT_1/advances/overdue',
        '/contributions',
        '/contributions/reconcile',
        '/bank-reconciliation',
      ]) {
        expect(redirectFor(path, clanHeadSession), isNull);
      }
    });
  });

  group('S4-06: Admin Portal route guards', () {
    const globalAdminSession = DualRbacSession(
      accountId: 'ACC_GLOBAL_ADMIN',
      memberId: '',
      fullName: 'Quản trị viên Hệ thống',
      branchName: '',
      globalRoles: {SystemRole.roleAdmin},
    );

    test('Allows ROLE_ADMIN on all /admin/* routes and redirects non-admins to /home', () {
      for (final path in [
        '/admin/dashboard',
        '/admin/clans',
        '/admin/accounts',
        '/admin/backups',
      ]) {
        expect(redirectFor(path, globalAdminSession), isNull);
        expect(redirectFor(path, clanHeadSession), '/home');
        expect(redirectFor(path, branchHeadSession), '/home');
        expect(redirectFor(path, memberSession), '/home');
      }
    });
  });

  group('S4-18 (#358): Overdue advances menu & route guard', () {
    test('Allows CLAN_HEAD, BRANCH_HEAD and BTC roles on /finance/overdue-advances and redirects plain MEMBER', () {
      expect(redirectFor('/finance/overdue-advances', clanHeadSession), isNull);
      expect(
        redirectFor('/finance/overdue-advances', branchHeadSession),
        isNull,
      );
      expect(
        redirectFor('/finance/overdue-advances', treasurerSession),
        isNull,
      );
      expect(
        redirectFor('/finance/overdue-advances', headOfOrgSession),
        isNull,
      );
      expect(
        redirectFor('/finance/overdue-advances', organizerSession),
        isNull,
      );
      expect(
        redirectFor('/finance/overdue-advances', memberSession),
        '/finance/ledger',
      );
    });
  });

  group('S4-16 (#349): Public /position-link deep link', () {
    const unauth = AuthState(status: AuthStatus.unauthenticated);
    const emptySession = DualRbacSession(
      accountId: '',
      memberId: '',
      fullName: '',
      branchName: '',
      globalRoles: {},
    );

    test('Allows unauthenticated /position-link while redirecting protected routes to /login', () {
      expect(
        resolveAppRouteRedirect(
          path: '/position-link',
          isDebugMode: false,
          auth: unauth,
          session: emptySession,
        ),
        isNull,
      );
      expect(
        resolveAppRouteRedirect(
          path: '/home',
          isDebugMode: false,
          auth: unauth,
          session: emptySession,
        ),
        '/login',
      );
    });

    testWidgets(
      'Opening /position-link?code=XYZ unauthenticated preserves query params on InviteCodeScreen',
      (WidgetTester tester) async {
        late GoRouter router;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              initialLocationProvider.overrideWithValue(
                '/position-link?code=XYZ',
              ),
            ],
            child: Consumer(
              builder: (context, ref, _) {
                router = ref.watch(appRouterProvider);
                return MaterialApp.router(routerConfig: router);
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        final screenFinder = find.byType(InviteCodeScreen);
        expect(screenFinder, findsOneWidget);
        expect(
          tester.widget<InviteCodeScreen>(screenFinder).initialCode,
          'XYZ',
        );
        expect(
          router.routeInformationProvider.value.uri.path,
          '/position-link',
        );
        expect(
          router.routeInformationProvider.value.uri.queryParameters['code'],
          'XYZ',
        );
        expect(find.text('XYZ'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
