import 'package:familyfund_app/core/security/rbac_models.dart';
import 'package:familyfund_app/core/storage/secure_token_storage.dart';
import 'package:familyfund_app/features/audit/data/models/audit_log_models.dart';
import 'package:familyfund_app/features/audit/data/repositories/audit_repository_impl.dart';
import 'package:familyfund_app/features/audit/domain/repositories/audit_repository.dart';
import 'package:familyfund_app/features/audit/presentation/providers/audit_providers.dart';
import 'package:familyfund_app/features/auth/data/models/auth_models.dart';
import 'package:familyfund_app/features/auth/presentation/providers/auth_state_provider.dart';
import 'package:familyfund_app/features/event/data/models/event_models.dart';
import 'package:familyfund_app/features/event/presentation/providers/event_providers.dart';
import 'package:familyfund_app/features/event/presentation/widgets/event_card.dart';
import 'package:familyfund_app/features/genealogy/data/models/branch_models.dart';
import 'package:familyfund_app/features/genealogy/data/repositories/genealogy_repository_impl.dart';
import 'package:familyfund_app/features/genealogy/domain/entities/family_branch.dart';
import 'package:familyfund_app/features/genealogy/domain/repositories/genealogy_repository.dart';
import 'package:familyfund_app/features/genealogy/presentation/providers/genealogy_providers.dart';
import 'package:familyfund_app/features/notification/data/models/notification_models.dart';
import 'package:familyfund_app/features/notification/data/repositories/notification_repository_impl.dart';
import 'package:familyfund_app/features/notification/domain/repositories/notification_repository.dart';
import 'package:familyfund_app/features/notification/presentation/providers/notification_providers.dart';
import 'package:familyfund_app/features/role/data/models/role_models.dart';
import 'package:familyfund_app/features/role/data/repositories/role_repository_impl.dart';
import 'package:familyfund_app/features/role/domain/repositories/role_repository.dart';
import 'package:familyfund_app/features/role/presentation/screens/role_management_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAuditRepo implements AuditRepository {
  @override
  Future<AuditLogPageResponse> getAuditLogs(AuditLogFilter filter) async {
    return AuditLogPageResponse(
      items: [
        AuditLogItemModel(
          auditId: 'A1',
          actionType: 'ASSIGN',
          entityType: 'ROLE',
          createdAt: DateTime(2026, 6, 1, 10, 0),
          hasDiff: true,
        ),
        AuditLogItemModel(
          auditId: 'A2',
          actionType: 'ASSIGN_PERSONNEL',
          entityType: 'EVENT_PERSONNEL',
          createdAt: DateTime(2026, 6, 1, 10, 5),
          hasDiff: false,
        ),
        AuditLogItemModel(
          auditId: 'A3',
          actionType: 'APPROVE',
          entityType: 'JOIN_REQUEST',
          createdAt: DateTime(2026, 6, 1, 10, 10),
          hasDiff: true,
        ),
        AuditLogItemModel(
          auditId: 'A4',
          actionType: 'CREATE',
          entityType: 'BRANCH',
          createdAt: DateTime(2026, 6, 1, 10, 15),
          hasDiff: false,
        ),
      ],
      page: 0,
      size: 20,
      totalElements: 42,
      totalPages: 3,
    );
  }

  @override
  Future<AuditLogDetailModel> getAuditLogDetail(String auditId) {
    throw UnimplementedError();
  }
}

class _FailingRoleRepo implements RoleRepository {
  @override
  Future<RoleManagementOverviewModel> getOverview() async {
    throw Exception('Mất kết nối máy chủ phân quyền');
  }

  @override
  Future<List<AuditLogModel>> getAuditLogs({
    String? memberId,
    String? scopeType,
    String? scopeId,
  }) async {
    return const [];
  }

  @override
  Future<RoleAssignmentResponseDto> assignRole(
    RoleAssignmentRequestDto request,
  ) {
    throw UnimplementedError();
  }

  @override
  Future<RoleAssignmentResponseDto> revokeRole(
    RoleRevocationRequestDto request,
  ) {
    throw UnimplementedError();
  }
}

class _StubEventListNotifier extends EventListNotifier {
  @override
  EventListState build() => const EventListState();

  @override
  Future<void> loadEvents({bool showLoading = false}) async {}
}

class _ClanHeadSessionNotifier extends DualRbacSessionNotifier {
  @override
  DualRbacSession build() => const DualRbacSession(
    accountId: 'ACC_HEAD',
    memberId: 'MEM_HEAD',
    fullName: 'Trưởng Tộc',
    branchName: 'Chi Gốc',
    globalRoles: {SystemRole.roleClanHead},
  );
}

class _UnauthAuthNotifier extends AuthNotifier {
  @override
  AuthState build() => const AuthState(status: AuthStatus.unauthenticated);
}

class _CountingNotificationRepo extends Fake implements NotificationRepository {
  int calls = 0;

  @override
  Future<List<NotificationModel>> getNotifications({
    NotificationCategoryEnum? category,
    bool? isRead,
    int page = 0,
    int size = 20,
  }) async {
    calls++;
    return const [];
  }

  @override
  Future<UnreadCountModel> getUnreadSummary() async {
    calls++;
    return const UnreadCountModel();
  }
}

class _CountingGenealogyRepo extends Fake implements GenealogyRepository {
  int calls = 0;

  @override
  Future<FamilyBranchDetail> getRootBranch() async {
    calls++;
    throw UnimplementedError();
  }

  @override
  Future<BranchTreeNodeDto> getBranchTree() async {
    calls++;
    throw UnimplementedError();
  }

  @override
  Future<List<BranchMemberItem>> getBranchMembers(String branchId) async {
    calls++;
    return const [];
  }
}

void main() {
  test('#272: EventModel.fromJson converts UTC timestamps to local time', () {
    final model = EventModel.fromJson({
      'eventId': 'EVT_UTC',
      'eventName': 'Giỗ Tổ',
      'eventDatetime': '2099-05-01T08:00:00Z',
      'location': 'Từ Đường',
      'estimatedBudget': 1000000,
      'status': 'Closed',
      'createdAt': '2026-01-01T00:00:00Z',
      'updatedAt': '2026-01-02T00:00:00Z',
      'closedAt': '2099-05-02T08:00:00Z',
    });

    expect(model.eventDatetime.isUtc, isFalse);
    expect(model.createdAt.isUtc, isFalse);
    expect(model.updatedAt.isUtc, isFalse);
    expect(model.closedAt?.isUtc, isFalse);
  });

  testWidgets(
    '#272: EventCard distinguishes Closed, Ended, expired registration, and hides member actions',
    (tester) async {
      final now = DateTime.now();

      Widget cardFor(EventModel event) {
        return ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: EventCard(
                  event: event,
                  onTap: () {},
                  onAssignPersonnel: () {},
                  onChangeStatus: () {},
                  canAssignPersonnel: false,
                  canChangeStatus: false,
                ),
              ),
            ),
          ),
        );
      }

      // 1. Ended -> "Đã Bế Mạc" + no fake "300 Khách" + no member status button
      await tester.pumpWidget(
        cardFor(
          EventModel(
            eventId: 'E_END',
            eventName: 'Lễ Đã Bế Mạc',
            eventDatetime: now.subtract(const Duration(days: 2)),
            location: 'Từ Đường',
            estimatedBudget: 5000000,
            status: 'Ended',
            createdAt: now,
            updatedAt: now,
          ),
        ),
      );
      expect(find.text('Đã kết thúc'), findsOneWidget);
      expect(find.text('300 Khách'), findsNothing);
      expect(find.text('Chuyển Bước →'), findsNothing);
      expect(find.text('Xem Lịch sử'), findsNothing);

      // 2. Closed -> "Đã Khóa Sổ"
      await tester.pumpWidget(
        cardFor(
          EventModel(
            eventId: 'E_CLS',
            eventName: 'Lễ Đã Khóa Sổ',
            eventDatetime: now.subtract(const Duration(days: 5)),
            location: 'Từ Đường',
            estimatedBudget: 5000000,
            status: 'Closed',
            createdAt: now,
            updatedAt: now,
          ),
        ),
      );
      expect(find.text('Đã Khóa Sổ'), findsOneWidget);
      expect(find.text('Đã kết thúc'), findsNothing);
      expect(find.text('Chuyển Bước →'), findsNothing);
      expect(find.text('Xem Lịch sử'), findsNothing);

      // 3. RegistrationOpen past deadline -> "Hết Hạn Ghi Danh"
      await tester.pumpWidget(
        cardFor(
          EventModel(
            eventId: 'E_EXP',
            eventName: 'Lễ Hết Hạn',
            eventDatetime: now.add(const Duration(days: 3)),
            registrationDeadline: now.subtract(const Duration(hours: 2)),
            location: 'Từ Đường',
            estimatedBudget: 5000000,
            status: 'RegistrationOpen',
            createdAt: now,
            updatedAt: now,
          ),
        ),
      );
      expect(find.text('Hết Hạn Ghi Danh'), findsOneWidget);
    },
  );

  test(
    '#273: auditStatsProvider derives counts from loaded audit logs',
    () async {
      final container = ProviderContainer(
        overrides: [
          auditRepositoryProvider.overrideWithValue(_FakeAuditRepo()),
        ],
      );
      addTearDown(container.dispose);

      await container.read(auditLogsProvider.future);
      final stats = container.read(auditStatsProvider);

      expect(stats.totalCount, 42);
      expect(stats.assignCount, 2);
      expect(stats.joinCount, 1);
      expect(stats.genealogyCount, 1);
    },
  );

  testWidgets(
    '#273: RoleManagementScreen surfaces load errors with retry button',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            roleRepositoryProvider.overrideWithValue(_FailingRoleRepo()),
            eventListProvider.overrideWith(_StubEventListNotifier.new),
            dualRbacSessionProvider.overrideWith(_ClanHeadSessionNotifier.new),
          ],
          child: const MaterialApp(home: RoleManagementScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Mất kết nối máy chủ phân quyền'),
        findsOneWidget,
      );
      expect(find.text('Thử lại'), findsOneWidget);
    },
  );

  test(
    '#270: SendRegistrationOtpResponseDto parses debugOtp from backend JSON',
    () {
      final dto = SendRegistrationOtpResponseDto.fromJson({
        'challengeId': 'CHG_1',
        'maskedDestination': '098****81',
        'channel': 'PHONE',
        'expiresInSeconds': 300,
        'debugOtp': '141495',
      });

      expect(dto.challengeId, 'CHG_1');
      expect(dto.maskedDestination, '098****81');
      expect(dto.debugOtpCode, '141495');
    },
  );

  test('#273: Unauthenticated privateSessionRevision advance triggers 0 notification/branch fetches', () async {
    final notifRepo = _CountingNotificationRepo();
    final geneRepo = _CountingGenealogyRepo();
    final container = ProviderContainer(
      overrides: [
        authStateProvider.overrideWith(_UnauthAuthNotifier.new),
        notificationRepositoryProvider.overrideWithValue(notifRepo),
        genealogyRepositoryProvider.overrideWithValue(geneRepo),
      ],
    );
    addTearDown(container.dispose);

    container.read(notificationListProvider);
    container.read(rootBranchProvider);
    container.read(branchTreeProvider);
    container.read(branchMembersProvider('BR_ROOT'));
    container.read(privateSessionRevisionProvider.notifier).advance();
    await Future<void>.delayed(Duration.zero);

    expect(notifRepo.calls, 0);
    expect(geneRepo.calls, 0);
  });
}
