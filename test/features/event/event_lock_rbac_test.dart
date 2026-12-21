import 'package:familyfund_app/core/security/rbac_models.dart';
import 'package:familyfund_app/features/event/data/models/event_budget_models.dart';
import 'package:familyfund_app/features/event/data/models/event_lock_precheck_models.dart';
import 'package:familyfund_app/features/event/data/models/event_models.dart';
import 'package:familyfund_app/features/event/presentation/providers/event_lock_providers.dart';
import 'package:familyfund_app/features/event/presentation/providers/event_providers.dart';
import 'package:familyfund_app/features/event/presentation/screens/event_lock_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FixedSessionNotifier extends DualRbacSessionNotifier {
  final DualRbacSession _fixed;
  _FixedSessionNotifier(this._fixed);

  @override
  DualRbacSession build() => _fixed;
}

void main() {
  final precheckReady = EventLockPrecheckModel(
    eventId: 'EVT_END',
    eventName: 'Đại Lễ Giỗ Tổ 2026',
    status: 'Ended',
    canClose: true,
    summaryMessage: 'Sẵn sàng khóa sổ sự kiện',
    needsExplanationCount: 0,
    needsExplanationVouchers: const [],
    unsettledAdvanceCount: 0,
    unsettledAdvanceVouchers: const [],
    uncompletedTaskCount: 0,
    uncompletedTasks: const [],
    checkedAt: DateTime(2026, 4, 26, 10),
  );

  final endedEvent = EventModel(
    eventId: 'EVT_END',
    eventName: 'Đại Lễ Giỗ Tổ 2026',
    eventDatetime: DateTime(2026, 4, 26, 8),
    location: 'Từ đường',
    status: 'Ended',
    createdAt: DateTime(2026, 4, 1),
    updatedAt: DateTime(2026, 4, 26),
    personnel: const [
      EventPersonnelModel(
        memberId: 'MEM_BTC',
        memberName: 'Nguyễn Văn BTC',
        eventRole: 'HeadOfOrganizer',
      ),
      EventPersonnelModel(
        memberId: 'MEM_TR',
        memberName: 'Nguyễn Thị Thủ Quỹ',
        eventRole: 'EventTreasurer',
      ),
    ],
  );

  const budgetSummary = EventBudgetSummaryModel(
    eventId: 'EVT_END',
    eventName: 'Đại Lễ Giỗ Tổ 2026',
    eventStatus: 'Ended',
    estimatedBudget: 50000000,
    totalAdvanceBudget: 25000000,
    totalAdvanceAmount: 20000000,
    totalActualExpenseAmount: 18000000,
    verifiedActualExpenseAmount: 18000000,
    unallocatedBudget: 25000000,
    remainingBudgetByAdvance: 30000000,
    remainingBudgetByActualExpense: 32000000,
    overrunAmount: 0,
    taskBudgetUtilizationPercent: 50,
    advanceUtilizationPercent: 40,
    actualExpenseUtilizationPercent: 36,
    isOverBudget: false,
    isAdvanceOverEstimated: false,
    isActualExpenseOverEstimated: false,
    isTaskBudgetOverEstimated: false,
    hasTaskOverBudget: false,
    warningLevel: 'SAFE',
    warningMessages: [],
    totalTaskCount: 2,
    totalAdvanceVoucherCount: 1,
    totalSettlementVoucherCount: 1,
    needsExplanationVoucherCount: 0,
    taskBreakdowns: [],
  );

  Widget buildScreen(DualRbacSession session) {
    return ProviderScope(
      overrides: [
        dualRbacSessionProvider.overrideWith(
          () => _FixedSessionNotifier(session),
        ),
        eventLockPrecheckProvider('EVT_END')
            .overrideWith((ref) async => precheckReady),
        eventDetailsProvider('EVT_END').overrideWith((ref) async => endedEvent),
        eventBudgetSummaryProvider('EVT_END')
            .overrideWith((ref) async => budgetSummary),
      ],
      child: const MaterialApp(home: EventLockScreen(eventId: 'EVT_END')),
    );
  }

  testWidgets(
    'S4-03: Hides close button for HeadOfOrganizer while keeping US-57 checklist visible',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      const headOfOrgSession = DualRbacSession(
        accountId: 'ACC_BTC',
        memberId: 'MEM_BTC',
        fullName: 'Nguyễn Văn BTC',
        branchName: 'Chi 1',
        globalRoles: {SystemRole.roleMember},
        eventRolesByEventId: {
          'EVT_END': [
            EventPermissionContext(
              eventId: 'EVT_END',
              role: EventContextualRole.headOfOrganizer,
              eventStatus: EventLifecycleStatus.ended,
            ),
          ],
        },
      );

      await tester.pumpWidget(buildScreen(headOfOrgSession));
      await tester.pumpAndSettle();

      expect(
        find.text('Checklist Thẩm Định Điều Kiện Khóa Sổ (US-57)'),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('event_lock_readonly_notice')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('event_lock_close_button')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'S4-03: Shows close button for active EventTreasurer and ROLE_CLAN_HEAD',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      const treasurerSession = DualRbacSession(
        accountId: 'ACC_TR',
        memberId: 'MEM_TR',
        fullName: 'Nguyễn Thị Thủ Quỹ',
        branchName: 'Chi 1',
        globalRoles: {SystemRole.roleMember},
        eventRolesByEventId: {
          'EVT_END': [
            EventPermissionContext(
              eventId: 'EVT_END',
              role: EventContextualRole.eventTreasurer,
              eventStatus: EventLifecycleStatus.ended,
            ),
          ],
        },
      );

      await tester.pumpWidget(buildScreen(treasurerSession));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('event_lock_close_button')), findsOneWidget);
      expect(find.byKey(const Key('event_lock_readonly_notice')), findsNothing);

      const clanHeadSession = DualRbacSession(
        accountId: 'ACC_CH',
        memberId: 'MEM_CH',
        fullName: 'Trưởng Tộc',
        branchName: 'Chi Gốc',
        globalRoles: {SystemRole.roleClanHead},
      );

      await tester.pumpWidget(buildScreen(clanHeadSession));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('event_lock_close_button')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
