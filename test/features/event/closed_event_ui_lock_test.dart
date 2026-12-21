import 'package:familyfund_app/core/security/rbac_models.dart';
import 'package:familyfund_app/features/event/data/models/event_models.dart';
import 'package:familyfund_app/features/event/presentation/providers/event_providers.dart';
import 'package:familyfund_app/features/event/presentation/widgets/event_card.dart';
import 'package:familyfund_app/features/event/presentation/widgets/event_detail_dialog.dart';
import 'package:familyfund_app/features/role/data/models/role_models.dart';
import 'package:familyfund_app/features/role/presentation/providers/role_providers.dart';
import 'package:familyfund_app/features/role/presentation/widgets/assign_role_bottom_sheet.dart';
import 'package:familyfund_app/features/role/presentation/widgets/event_roles_tab.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _FixedSessionNotifier extends DualRbacSessionNotifier {
  final DualRbacSession _fixed;
  _FixedSessionNotifier(this._fixed);

  @override
  DualRbacSession build() => _fixed;
}

class _FixedEventListNotifier extends EventListNotifier {
  final EventListState _fixed;
  _FixedEventListNotifier(this._fixed);

  @override
  EventListState build() => _fixed;
}

class _FixedRoleManagementNotifier extends RoleManagementNotifier {
  final RoleManagementState _fixed;
  _FixedRoleManagementNotifier(this._fixed);

  @override
  RoleManagementState build() => _fixed;
}

void main() {
  final now = DateTime(2026, 4, 26, 8);
  final closedEvent = EventModel(
    eventId: 'EVT_CLOSED',
    eventName: 'Lễ Đã Khóa Sổ',
    eventDatetime: now,
    location: 'Từ đường',
    status: 'Closed',
    createdAt: now,
    updatedAt: now,
    personnel: const [
      EventPersonnelModel(
        memberId: 'MEM_1',
        memberName: 'Nguyễn Văn A',
        eventRole: 'HeadOfOrganizer',
        isReadOnly: true,
      ),
      EventPersonnelModel(
        memberId: 'MEM_2',
        memberName: 'Nguyễn Thị B',
        eventRole: 'EventTreasurer',
        isReadOnly: true,
      ),
    ],
  );

  const clanHeadSession = DualRbacSession(
    accountId: 'ACC_CH',
    memberId: 'MEM_CH',
    fullName: 'Trưởng Tộc',
    branchName: 'Chi Gốc',
    globalRoles: {SystemRole.roleClanHead},
  );

  for (final scenario in [
    ('Ongoing', 'HeadOfOrganizer', false, 'Chuyển Bước →'),
    ('Ended', 'HeadOfOrganizer', false, ''),
    ('Ended', 'EventTreasurer', true, ''),
    ('Ended', 'EventTreasurer', false, 'Khóa sổ'),
    ('Closed', 'EventTreasurer', false, ''),
  ]) {
    final (status, role, readOnly, action) = scenario;
    testWidgets('S4-03: $status $role readOnly=$readOnly', (tester) async {
      const session = DualRbacSession(
        accountId: 'ACC_1',
        memberId: 'MEM_1',
        fullName: 'An',
        branchName: 'Chi Gốc',
        globalRoles: {SystemRole.roleMember},
      );
      final event = EventModel(
        eventId: 'EVT_1',
        eventName: 'Lễ họ',
        eventDatetime: now,
        location: 'Từ đường',
        status: status,
        createdAt: now,
        updatedAt: now,
        personnel: [
          EventPersonnelModel(
            memberId: session.memberId,
            memberName: session.fullName,
            eventRole: role,
            isReadOnly: readOnly,
          ),
        ],
      );
      var transitions = 0;
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => Scaffold(
              body: EventCard(
                event: event,
                onTap: () {},
                onAssignPersonnel: () {},
                onChangeStatus: () => transitions++,
                canChangeStatus: session.canOperateEvent(
                  personnel: event.personnel,
                  eventId: event.eventId,
                ),
                canCloseEvent: session.canCloseEvent(
                  personnel: event.personnel,
                  eventId: event.eventId,
                ),
              ),
            ),
          ),
          GoRoute(
            path: '/events/EVT_1/lock',
            builder: (_, _) => const Scaffold(body: Text('Lock precheck')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      for (final label in ['Chuyển Bước →', 'Khóa sổ']) {
        expect(
          find.text(label),
          action == label ? findsOneWidget : findsNothing,
        );
      }
      if (action.isNotEmpty) {
        await tester.tap(find.text(action));
        await tester.pumpAndSettle();
      }
      expect(transitions, status == 'Ongoing' ? 1 : 0);
      if (action == 'Khóa sổ') {
        expect(find.text('Lock precheck'), findsOneWidget);
      }
    });
  }

  testWidgets(
    'S4-04: EventCard hides assign personnel button when event is Closed',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: EventCard(
              event: closedEvent,
              onTap: () {},
              onAssignPersonnel: () {},
              onChangeStatus: () {},
              canAssignPersonnel: true,
              canChangeStatus: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byTooltip('Chỉ định nhân sự BTC'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'S4-04: EventDetailDialog hides Phân công button and shows read-only badge when Closed',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dualRbacSessionProvider.overrideWith(
              () => _FixedSessionNotifier(clanHeadSession),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(body: EventDetailDialog(event: closedEvent)),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Phân công'), findsNothing);
      expect(
        find.byKey(const Key('event_detail_closed_readonly_badge')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'S4-04: EventRolesTab locks assign and revoke controls when event is Closed',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            eventListProvider.overrideWith(
              () => _FixedEventListNotifier(
                EventListState(events: [closedEvent]),
              ),
            ),
            roleManagementProvider.overrideWith(
              () => _FixedRoleManagementNotifier(
                const RoleManagementState(selectedEventId: 'EVT_CLOSED'),
              ),
            ),
          ],
          child: const MaterialApp(home: Scaffold(body: EventRolesTab())),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('event_roles_closed_banner')),
        findsOneWidget,
      );
      expect(find.text('Bổ Nhiệm'), findsNothing);
      expect(find.text('Thêm Thủ Quỹ'), findsNothing);
      expect(find.text('Thêm Thành Viên'), findsNothing);
      expect(find.byTooltip('Thu hồi quyền hạn'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'S4-04: AssignRoleBottomSheet excludes closed events and disables submit when none are open',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            eventListProvider.overrideWith(
              () => _FixedEventListNotifier(
                EventListState(events: [closedEvent]),
              ),
            ),
            roleManagementProvider.overrideWith(
              () => _FixedRoleManagementNotifier(const RoleManagementState()),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: AssignRoleBottomSheet(
                initialScope: RoleScopeType.event,
                initialTargetId: 'EVT_CLOSED',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('assign_role_no_open_events_notice')),
        findsOneWidget,
      );
      final submitBtn = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Xác Nhận Chỉ Định'),
      );
      expect(submitBtn.onPressed, isNull);
      expect(tester.takeException(), isNull);
    },
  );
}
