import 'dart:typed_data';

import 'package:familyfund_app/core/security/rbac_models.dart';
import 'package:familyfund_app/features/event/data/models/event_budget_models.dart';
import 'package:familyfund_app/features/event/data/models/event_models.dart';
import 'package:familyfund_app/features/event/data/repositories/event_repository_impl.dart';
import 'package:familyfund_app/features/event/domain/repositories/event_repository.dart';
import 'package:familyfund_app/features/event/presentation/providers/event_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _SeededDualRbacNotifier extends DualRbacSessionNotifier {
  final DualRbacSession initial;
  _SeededDualRbacNotifier(this.initial);

  @override
  DualRbacSession build() => initial;
}

class _FakeEventRepository implements EventRepository {
  Map<String, EventModel> detailsById;

  _FakeEventRepository({this.detailsById = const {}});

  @override
  Future<List<EventModel>> getEvents() async => detailsById.values.toList();

  @override
  Future<EventModel> getEventDetail(String eventId) async {
    final detail = detailsById[eventId];
    if (detail == null) {
      throw StateError('Missing stubbed event detail for $eventId');
    }
    return detail;
  }

  @override
  Future<EventModel> createEvent(CreateEventRequestDto request) =>
      throw UnimplementedError();

  @override
  Future<EventModel> updateEvent(
    String eventId,
    UpdateEventRequestDto request,
  ) => throw UnimplementedError();

  @override
  Future<EventModel> updateEventStatus(String eventId, String newStatus) =>
      throw UnimplementedError();

  @override
  Future<List<EventPersonnelModel>> assignPersonnel(
    String eventId,
    AssignPersonnelRequestDto request,
  ) => throw UnimplementedError();

  @override
  Future<List<EventNotificationModel>> getEventNotifications(String eventId) =>
      throw UnimplementedError();

  @override
  Future<RegistrationModel> submitRegistrationChange(
    String eventId,
    String registrationId,
    RegistrationChange change,
  ) => throw UnimplementedError();

  @override
  Future<List<RegistrationModel>> pendingRegistrations(String eventId) =>
      throw UnimplementedError();

  int registrationReads = 0;

  @override
  Future<RegistrationModel?> getMyRegistration(String eventId) async {
    registrationReads++;
    return null;
  }

  @override
  Future<RegistrationModel> registerAttendees(
    String eventId,
    RegisterAttendeesRequestDto request,
  ) => throw UnimplementedError();

  @override
  Future<RegistrationModel> updateRegistration(
    String registrationId,
    UpdateRegistrationRequestDto request,
  ) => throw UnimplementedError();

  @override
  Future<RegistrationModel> cancelRegistration(String registrationId) =>
      throw UnimplementedError();

  @override
  Future<EventLogisticsSummaryModel> getEventRegistrationSummary(
    String eventId, {
    String? branchId,
  }) => throw UnimplementedError();

  @override
  Future<Uint8List> exportEventRegistrationSummary(
    String eventId, {
    String? branchId,
    String format = 'xlsx',
  }) => throw UnimplementedError();

  @override
  Future<EventBudgetSummaryModel> getEventBudgetSummary(String eventId) =>
      throw UnimplementedError();
}

EventModel _buildEvent({
  required String eventId,
  String status = 'Ongoing',
  List<EventPersonnelModel> personnel = const [],
}) {
  final now = DateTime(2026, 4, 26, 8);
  return EventModel(
    eventId: eventId,
    eventName: 'Sự kiện $eventId',
    eventDatetime: now,
    location: 'Từ đường',
    status: status,
    createdAt: now,
    updatedAt: now,
    personnel: personnel,
  );
}

ProviderContainer _createContainer({
  required DualRbacSession initialSession,
  _FakeEventRepository? repository,
}) {
  final container = ProviderContainer(
    overrides: [
      dualRbacSessionProvider.overrideWith(
        () => _SeededDualRbacNotifier(initialSession),
      ),
      if (repository != null)
        eventRepositoryProvider.overrideWithValue(repository),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  const memberId = 'MEM_USER_1';

  DualRbacSession baseMemberSession({
    Map<String, List<EventPermissionContext>> eventRoles = const {},
    PortalWorkspaceMode mode = PortalWorkspaceMode.memberPortal,
  }) {
    return DualRbacSession(
      accountId: 'ACC_1',
      memberId: memberId,
      fullName: 'Nguyễn Văn A',
      branchName: 'Chi 1',
      globalRoles: const {SystemRole.roleMember},
      eventRolesByEventId: eventRoles,
      activePortalMode: mode,
    );
  }

  test(
    'reopening an event fetches registration again in the same session',
    () async {
      final repository = _FakeEventRepository();
      final container = _createContainer(
        initialSession: baseMemberSession(),
        repository: repository,
      );
      final registration = myRegistrationProvider('EVENT_1');
      for (final expected in [1, 2]) {
        final subscription = container.listen(registration, (_, _) {});
        await container.read(registration.future);
        expect(repository.registrationReads, expected);
        subscription.close();
        await container.pump();
      }
    },
  );

  group('Multi-role storage & revocation in DualRbacSessionNotifier', () {
    test('keeps all contextual roles for the same eventId sorted deterministically', () {
      final container = _createContainer(initialSession: baseMemberSession());
      final notifier = container.read(dualRbacSessionProvider.notifier);

      notifier.syncEventRolesFromEvents([
        _buildEvent(
          eventId: 'EVT_1',
          personnel: const [
            EventPersonnelModel(
              memberId: memberId,
              eventRole: 'EventTreasurer',
            ),
            EventPersonnelModel(
              memberId: memberId,
              eventRole: 'HeadOfOrganizer',
            ),
            EventPersonnelModel(
              memberId: 'MEM_OTHER',
              eventRole: 'OrganizerMember',
            ),
          ],
        ),
      ]);

      final session = container.read(dualRbacSessionProvider);
      final roles = session.rolesForEvent('EVT_1');
      expect(roles.length, 2);
      expect(roles.map((r) => r.role).toList(), [
        EventContextualRole.headOfOrganizer,
        EventContextualRole.eventTreasurer,
      ]);
      expect(
        () => roles.add(
          const EventPermissionContext(
            eventId: 'EVT_1',
            role: EventContextualRole.organizerMember,
            eventStatus: EventLifecycleStatus.ongoing,
          ),
        ),
        throwsUnsupportedError,
      );
      expect(session.canOperateEvent(eventId: 'EVT_1'), isTrue);
      expect(session.canManageTasks(isClosed: false, eventId: 'EVT_1'), isTrue);
      expect(
        session.canDisburseAdvanceVoucher(isClosed: false, eventId: 'EVT_1'),
        isTrue,
      );
      expect(session.canProposeCommonFundDisbursement, isTrue);
      expect(session.canAccessManagementPortal, isTrue);
    });

    test(
      'partial role revocation removes only the revoked role on that event',
      () {
        final container = _createContainer(
          initialSession: baseMemberSession(
            eventRoles: const {
              'EVT_1': [
                EventPermissionContext(
                  eventId: 'EVT_1',
                  role: EventContextualRole.headOfOrganizer,
                  eventStatus: EventLifecycleStatus.ongoing,
                ),
                EventPermissionContext(
                  eventId: 'EVT_1',
                  role: EventContextualRole.eventTreasurer,
                  eventStatus: EventLifecycleStatus.ongoing,
                ),
              ],
            },
          ),
        );

        container
            .read(dualRbacSessionProvider.notifier)
            .syncEventRolesFromEvents([
              _buildEvent(
                eventId: 'EVT_1',
                personnel: const [
                  EventPersonnelModel(
                    memberId: memberId,
                    eventRole: 'HeadOfOrganizer',
                  ),
                ],
              ),
            ]);

        final session = container.read(dualRbacSessionProvider);
        expect(session.rolesForEvent('EVT_1').map((r) => r.role).toList(), [
          EventContextualRole.headOfOrganizer,
        ]);
        expect(session.canOperateEvent(eventId: 'EVT_1'), isTrue);
        expect(
          session.canDisburseAdvanceVoucher(isClosed: false, eventId: 'EVT_1'),
          isFalse,
        );
      },
    );

    test('full role revocation removes event key and downgrades managementPortal to memberPortal', () {
      final container = _createContainer(
        initialSession: baseMemberSession(
          mode: PortalWorkspaceMode.managementPortal,
          eventRoles: const {
            'EVT_1': [
              EventPermissionContext(
                eventId: 'EVT_1',
                role: EventContextualRole.eventTreasurer,
                eventStatus: EventLifecycleStatus.ongoing,
              ),
            ],
          },
        ),
      );

      container.read(dualRbacSessionProvider.notifier).syncEventRolesFromEvents(
        [
          _buildEvent(
            eventId: 'EVT_1',
            personnel: const [
              EventPersonnelModel(
                memberId: 'MEM_SOMEONE_ELSE',
                eventRole: 'EventTreasurer',
              ),
            ],
          ),
        ],
      );

      final session = container.read(dualRbacSessionProvider);
      expect(session.eventRolesByEventId.containsKey('EVT_1'), isFalse);
      expect(session.canAccessManagementPortal, isFalse);
      expect(session.activePortalMode, PortalWorkspaceMode.memberPortal);
    });

    test(
      'full-list sync prunes deleted/missing events including empty list',
      () {
        final container = _createContainer(
          initialSession: baseMemberSession(
            mode: PortalWorkspaceMode.managementPortal,
            eventRoles: const {
              'EVT_OLD': [
                EventPermissionContext(
                  eventId: 'EVT_OLD',
                  role: EventContextualRole.headOfOrganizer,
                  eventStatus: EventLifecycleStatus.ongoing,
                ),
              ],
              'EVT_KEEP': [
                EventPermissionContext(
                  eventId: 'EVT_KEEP',
                  role: EventContextualRole.organizerMember,
                  eventStatus: EventLifecycleStatus.ongoing,
                ),
              ],
            },
          ),
        );
        final notifier = container.read(dualRbacSessionProvider.notifier);

        notifier.syncEventRolesFromEvents([
          _buildEvent(
            eventId: 'EVT_KEEP',
            personnel: const [
              EventPersonnelModel(
                memberId: memberId,
                eventRole: 'OrganizerMember',
              ),
            ],
          ),
        ]);
        var session = container.read(dualRbacSessionProvider);
        expect(session.eventRolesByEventId.keys.toList(), ['EVT_KEEP']);

        notifier.syncEventRolesFromEvents(const []);
        session = container.read(dualRbacSessionProvider);
        expect(session.eventRolesByEventId, isEmpty);
        expect(session.activePortalMode, PortalWorkspaceMode.memberPortal);
      },
    );

    test(
      'enforces per-role isReadOnlyFlag independently on the same event',
      () {
        final container = _createContainer(initialSession: baseMemberSession());

        container
            .read(dualRbacSessionProvider.notifier)
            .syncEventRolesFromEvents([
              _buildEvent(
                eventId: 'EVT_1',
                status: 'Ongoing',
                personnel: const [
                  EventPersonnelModel(
                    memberId: memberId,
                    eventRole: 'HeadOfOrganizer',
                    isReadOnly: true,
                  ),
                  EventPersonnelModel(
                    memberId: memberId,
                    eventRole: 'EventTreasurer',
                    isReadOnly: false,
                  ),
                ],
              ),
            ]);

        final session = container.read(dualRbacSessionProvider);
        expect(session.canOperateEvent(eventId: 'EVT_1'), isFalse);
        expect(
          session.canDisburseAdvanceVoucher(isClosed: false, eventId: 'EVT_1'),
          isTrue,
        );
      },
    );
  });

  group('eventDetailsProvider automatic RBAC sync', () {
    test('syncs multi-roles on open, clears revoked event without touching other events, and handles Closed state', () async {
      final fakeRepo = _FakeEventRepository(
        detailsById: {
          'EVT_1': _buildEvent(
            eventId: 'EVT_1',
            status: 'Ongoing',
            personnel: const [
              EventPersonnelModel(
                memberId: memberId,
                eventRole: 'HeadOfOrganizer',
              ),
              EventPersonnelModel(
                memberId: memberId,
                eventRole: 'EventTreasurer',
              ),
            ],
          ),
        },
      );
      final container = _createContainer(
        initialSession: baseMemberSession(
          eventRoles: const {
            'EVT_2': [
              EventPermissionContext(
                eventId: 'EVT_2',
                role: EventContextualRole.organizerMember,
                eventStatus: EventLifecycleStatus.ongoing,
              ),
            ],
          },
        ),
        repository: fakeRepo,
      );

      // 1. Open EVT_1 detail -> syncs both roles without pruning EVT_2
      await container.read(eventDetailsProvider('EVT_1').future);
      var session = container.read(dualRbacSessionProvider);
      expect(session.rolesForEvent('EVT_1').map((r) => r.role).toList(), [
        EventContextualRole.headOfOrganizer,
        EventContextualRole.eventTreasurer,
      ]);
      expect(session.rolesForEvent('EVT_2').map((r) => r.role).toList(), [
        EventContextualRole.organizerMember,
      ]);

      // 2. EVT_1 transitions to Closed with read-only flag
      fakeRepo.detailsById['EVT_1'] = _buildEvent(
        eventId: 'EVT_1',
        status: 'Closed',
        personnel: const [
          EventPersonnelModel(
            memberId: memberId,
            eventRole: 'EventTreasurer',
            isReadOnly: true,
          ),
        ],
      );
      container.invalidate(eventDetailsProvider('EVT_1'));
      await container.read(eventDetailsProvider('EVT_1').future);
      session = container.read(dualRbacSessionProvider);
      expect(session.canOperateEvent(eventId: 'EVT_1'), isFalse);
      expect(session.canManageTasks(isClosed: true, eventId: 'EVT_1'), isFalse);
      expect(
        session.canDisburseAdvanceVoucher(isClosed: true, eventId: 'EVT_1'),
        isFalse,
      );
      expect(session.canProposeLedgerAdjustment(eventId: 'EVT_1'), isTrue);

      // 3. Member revoked from EVT_1 -> EVT_1 cleared, EVT_2 preserved
      fakeRepo.detailsById['EVT_1'] = _buildEvent(
        eventId: 'EVT_1',
        status: 'Ongoing',
        personnel: const [],
      );
      container.invalidate(eventDetailsProvider('EVT_1'));
      await container.read(eventDetailsProvider('EVT_1').future);
      session = container.read(dualRbacSessionProvider);
      expect(session.eventRolesByEventId.containsKey('EVT_1'), isFalse);
      expect(session.eventRolesByEventId.containsKey('EVT_2'), isTrue);
    });

    test('S4-03: canCloseEvent allows active EventTreasurer/ClanHead/Admin and denies HeadOfOrganizer', () {
      const headOfOrgSession = DualRbacSession(
        accountId: 'ACC_BTC',
        memberId: 'MEM_BTC',
        fullName: 'Trưởng BTC',
        branchName: 'Chi 1',
        globalRoles: {SystemRole.roleMember},
        eventRolesByEventId: {
          'EVT_1': [
            EventPermissionContext(
              eventId: 'EVT_1',
              role: EventContextualRole.headOfOrganizer,
              eventStatus: EventLifecycleStatus.ended,
            ),
          ],
        },
      );
      const activeTreasurerSession = DualRbacSession(
        accountId: 'ACC_TR',
        memberId: 'MEM_TR',
        fullName: 'Thủ quỹ',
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
      const readOnlyTreasurerSession = DualRbacSession(
        accountId: 'ACC_TR',
        memberId: 'MEM_TR',
        fullName: 'Thủ quỹ',
        branchName: 'Chi 1',
        globalRoles: {SystemRole.roleMember},
        eventRolesByEventId: {
          'EVT_1': [
            EventPermissionContext(
              eventId: 'EVT_1',
              role: EventContextualRole.eventTreasurer,
              eventStatus: EventLifecycleStatus.closed,
              isReadOnlyFlag: true,
            ),
          ],
        },
      );
      const clanHeadSession = DualRbacSession(
        accountId: 'ACC_CH',
        memberId: 'MEM_CH',
        fullName: 'Trưởng tộc',
        branchName: 'Chi Gốc',
        globalRoles: {SystemRole.roleClanHead},
      );
      const adminSession = DualRbacSession(
        accountId: 'ACC_AD',
        memberId: '',
        fullName: 'Admin',
        branchName: '',
        globalRoles: {SystemRole.roleAdmin},
      );

      expect(headOfOrgSession.canCloseEvent(eventId: 'EVT_1'), isFalse);
      expect(headOfOrgSession.canAccessEventLock(eventId: 'EVT_1'), isTrue);
      expect(activeTreasurerSession.canCloseEvent(eventId: 'EVT_1'), isTrue);
      expect(readOnlyTreasurerSession.canCloseEvent(eventId: 'EVT_1'), isFalse);
      expect(clanHeadSession.canCloseEvent(eventId: 'EVT_1'), isTrue);
      expect(adminSession.canCloseEvent(eventId: 'EVT_1'), isTrue);
    });
  });
}
