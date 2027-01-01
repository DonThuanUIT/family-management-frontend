import 'package:familyfund_app/core/security/rbac_models.dart';
import 'package:familyfund_app/features/event/data/models/event_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _user = DualRbacSession(
  accountId: 'A',
  memberId: 'M',
  branchName: 'Chi 2',
  fullName: 'Nguyễn Văn An',
  managedBranchId: 'B2',
  globalRoles: {SystemRole.roleBranchHead},
);

class _Session extends DualRbacSessionNotifier {
  @override
  DualRbacSession build() => _user;
}

void main() {
  late ProviderContainer container;
  late DualRbacSessionNotifier notifier;
  DualRbacSession current() => container.read(dualRbacSessionProvider);
  setUp(() {
    container = ProviderContainer(
      overrides: [dualRbacSessionProvider.overrideWith(_Session.new)],
    );
    addTearDown(container.dispose);
    notifier = container.read(dualRbacSessionProvider.notifier);
  });

  test('A matching name never grants branch management', () {
    for (final id in [null, '', 'M3']) {
      expect(
        _user.canManageBranch(
          branchId: 'B3',
          representativeId: id,
          representativeName: _user.fullName,
        ),
        isFalse,
      );
    }
    expect(
      _user.canManageBranch(branchId: 'B2', representativeId: 'M3'),
      isFalse,
    );
    expect(
      _user.canManageBranch(branchId: 'B2', representativeId: ' M '),
      isTrue,
    );
  });

  test(
    'Clear branch, preserve unrelated updates, then assign a different branch',
    () {
      expect(_user.copyWith(fullName: 'B').managedBranchId, 'B2');
      expect(_user.copyWith(managedBranchId: null).managedBranchId, isNull);
      expect(_user.copyWith(managedBranchId: 'B4').managedBranchId, 'B4');
      for (final value in [null, '   ']) {
        notifier.setManagedBranchId('B2');
        notifier.setManagedBranchId(value);
        expect(current().managedBranchId, isNull);
        expect(current().canManageBranch(branchId: 'B2'), isFalse);
      }
      notifier.setManagedBranchId(' B3 ');
      expect(current().canManageBranch(branchId: 'B3'), isTrue);
    },
  );

  const people = [
    {'memberId': 'M', 'eventRole': 'EventTreasurer'},
    {'memberId': 'M', 'eventRole': 'HeadOfOrganizer', 'isReadOnly': true},
  ];
  test('Partial updates cannot unlock or restore a revoked event', () {
    notifier.syncEventRolesFromEvent({
      'eventId': 'E',
      'status': 'Closed',
      'personnel': people,
    });
    notifier.syncEventRolesFromEvent({'eventId': 'E', 'personnel': people});
    expect(current().canCloseEvent(eventId: 'E'), isFalse);
    notifier.syncEventRolesFromEvents([
      {'eventId': 'E', 'personnel': []},
      {'eventId': 'E', 'status': 'Ended'},
    ]);
    expect(current().rolesForEvent('E'), isEmpty);
  });
  for (final typed in [true, false]) {
    test(
      'Partial Closed update locks both roles, explicit [] revokes (typed=$typed)',
      () {
        notifier.syncEventRolesFromEvents([
          for (final id in ['E', 'F'])
            {'eventId': id, 'status': 'Ended', 'personnel': people},
        ]);
        final summary = {'eventId': 'E', 'status': 'Closed'};
        if (typed) {
          notifier.syncEventRolesFromEvent(
            EventModel.fromJson(summary).copyWith(eventName: 'Updated'),
          );
        } else {
          notifier.syncEventRolesFromEvents([
            summary,
            {'eventId': 'F'},
          ]);
        }
        expect(current().rolesForEvent('E'), hasLength(2));
        expect(
          current().rolesForEvent('E').every((r) => r.isEffectiveReadOnly),
          isTrue,
        );
        expect(
          current().rolesForEvent('E').where((r) => r.isReadOnlyFlag),
          hasLength(1),
        );
        expect(current().canCloseEvent(eventId: 'F'), isTrue);
        expect(
          current().canCloseEvent(eventId: 'E', personnel: people),
          isFalse,
        );
        expect(
          current().canDisburseAdvanceVoucher(
            eventId: 'E',
            isClosed: false,
            personnel: people,
          ),
          isFalse,
        );
        notifier.syncEventRolesFromEvent({'eventId': 'E', 'status': 'Ended'});
        expect(current().canCloseEvent(eventId: 'E'), isFalse);
        notifier.syncEventRolesFromEvent(
          EventModel.fromJson({...summary, 'personnel': []}),
        );
        expect(current().rolesForEvent('E'), isEmpty);
      },
    );
  }
}
