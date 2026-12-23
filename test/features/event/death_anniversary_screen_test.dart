import 'package:dio/dio.dart';
import 'package:familyfund_app/core/security/rbac_models.dart';
import 'package:familyfund_app/features/event/data/datasources/death_anniversary_remote_datasource.dart';
import 'package:familyfund_app/features/event/data/models/death_anniversary_models.dart';
import 'package:familyfund_app/features/event/presentation/screens/death_anniversary_screen.dart';
import 'package:familyfund_app/features/event/presentation/widgets/create_event_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeDeathAnniversaryDataSource extends DeathAnniversaryRemoteDataSource {
  _FakeDeathAnniversaryDataSource() : super(Dio());

  bool scanCalled = false;

  @override
  Future<List<DeathAnniversaryDto>> getUpcomingAnniversaries({
    String? from,
    int? days,
  }) async {
    return [
      DeathAnniversaryDto(
        memberId: 'MEM_ANCESTOR_1',
        memberFullName: 'Cụ Nguyễn Văn An',
        generation: 2,
        branchId: 'BR_1',
        branchName: 'Chi 1 - Nhánh Giáp',
        deathDateLunar: '15/02 Giáp Thìn',
        lunarDay: 15,
        lunarMonth: 2,
        anniversaryYear: 2026,
        anniversaryDate: DateTime(2026, 4, 2),
        daysRemaining: 3,
        milestoneDays: 3,
        reminderTriggered: true,
        alreadyReminded: true,
        suggestion: DeathAnniversaryEventSuggestionDto(
          suggestionId: 'SUG_1',
          memberId: 'MEM_ANCESTOR_1',
          eventName: 'Đám giỗ Cụ Nguyễn Văn An (15/02 ÂL)',
          eventDatetime: DateTime(2026, 4, 2, 8, 0),
          eventDateLunar: '15/02 Bính Ngọ',
          location: 'Nhà thờ Chi 1 - Nhánh Giáp',
          estimatedBudget: 15000000,
          description: 'Lễ giỗ thường niên Cụ Nguyễn Văn An tại Nhà thờ Chi 1.',
          daysRemaining: 3,
        ),
      ),
    ];
  }

  @override
  Future<List<DeathAnniversaryReminderDto>> getRemindersOfMember(
    String memberId,
  ) async {
    return [
      DeathAnniversaryReminderDto(
        reminderId: 'REM_1',
        memberId: memberId,
        anniversaryYear: 2026,
        lunarYear: 2026,
        milestoneDays: 14,
        anniversaryDate: DateTime(2026, 4, 2),
        triggerDate: DateTime(2026, 3, 19),
        recipientCount: 18,
      ),
    ];
  }

  @override
  Future<DeathAnniversaryScanResultDto> triggerScan({String? date}) async {
    scanCalled = true;
    return const DeathAnniversaryScanResultDto(
      remindersSent: 2,
      clanId: 'CLAN_1',
      referenceDate: '2026-03-30',
    );
  }
}

class _FixedSessionNotifier extends DualRbacSessionNotifier {
  final DualRbacSession _session;

  _FixedSessionNotifier(this._session);

  @override
  DualRbacSession build() => _session;
}

void main() {
  const clanHeadSession = DualRbacSession(
    accountId: 'ACC_CH',
    memberId: 'MEM_CH',
    fullName: 'Trưởng Tộc',
    branchName: 'Chi Gốc',
    globalRoles: {SystemRole.roleClanHead, SystemRole.roleMember},
  );

  const memberSession = DualRbacSession(
    accountId: 'ACC_MEM',
    memberId: 'MEM_1',
    fullName: 'Thành Viên',
    branchName: 'Chi 1',
    globalRoles: {SystemRole.roleMember},
  );

  group('S4-18 (#356/#357): DeathAnniversary models', () {
    test('parses DeathAnniversaryDto, ReminderDto, and ScanResultDto', () {
      final dto = DeathAnniversaryDto.fromJson({
        'memberId': 'MEM_1',
        'memberFullName': 'Cụ Lê Văn Bình',
        'generation': 3,
        'branchId': 'BR_2',
        'branchName': 'Chi 2',
        'deathDateLunar': '20/05 Ất Mùi',
        'anniversaryDate': '2026-07-04',
        'daysRemaining': 14,
        'milestoneDays': 14,
        'reminderTriggered': false,
        'alreadyReminded': true,
        'suggestion': {
          'suggestionId': 'SUG_2',
          'memberId': 'MEM_1',
          'eventName': 'Đám giỗ Cụ Lê Văn Bình',
          'eventDatetime': '2026-07-04T01:00:00Z',
          'eventDateLunar': '20/05 Bính Ngọ',
          'location': 'Từ đường Chi 2',
          'estimatedBudget': 20000000,
          'description': 'Cúng giỗ Cụ Lê Văn Bình.',
          'daysRemaining': 14,
        },
      });
      expect(dto.memberId, 'MEM_1');
      expect(dto.isReminded, isTrue);
      expect(dto.milestoneDays, 14);
      expect(dto.suggestion?.eventName, 'Đám giỗ Cụ Lê Văn Bình');
      expect(dto.suggestion?.estimatedBudget, 20000000);

      final rem = DeathAnniversaryReminderDto.fromJson({
        'reminderId': 'REM_9',
        'memberId': 'MEM_1',
        'milestoneDays': 3,
        'triggerDate': '2026-07-01',
        'recipientCount': 12,
      });
      expect(rem.milestoneDays, 3);
      expect(rem.recipientCount, 12);

      final scan = DeathAnniversaryScanResultDto.fromJson({
        'remindersSent': 4,
        'clanId': 'CLAN_9',
        'referenceDate': '2026-07-01',
      });
      expect(scan.remindersSent, 4);
      expect(scan.referenceDate, '2026-07-01');
    });
  });

  group('S4-18 (#356/#357): DeathAnniversaryScreen UI & Prefill', () {
    testWidgets(
      'Renders anniversaries, loads reminder history, scans, and prefills CreateEventSheet for CLAN_HEAD',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final fakeDataSource = _FakeDeathAnniversaryDataSource();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              dualRbacSessionProvider.overrideWith(
                () => _FixedSessionNotifier(clanHeadSession),
              ),
              deathAnniversaryRemoteDataSourceProvider.overrideWithValue(
                fakeDataSource,
              ),
            ],
            child: const MaterialApp(home: DeathAnniversaryScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Lịch & Nhắc Ngày Giỗ Âm Lịch'), findsOneWidget);
        expect(find.text('Cụ Nguyễn Văn An'), findsOneWidget);
        expect(find.text('Còn 3 ngày'), findsOneWidget);
        expect(find.text('Mốc 3 ngày'), findsOneWidget);
        expect(find.text('Đã nhắc'), findsOneWidget);

        // Load reminder history
        await tester.tap(
          find.byKey(const Key('load_reminders_MEM_ANCESTOR_1')),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('Mốc 14 ngày'), findsOneWidget);
        expect(find.textContaining('18 người nhận'), findsOneWidget);

        // Trigger manual scan
        await tester.tap(find.byKey(const Key('trigger_anniversary_scan_btn')));
        await tester.pumpAndSettle();
        expect(fakeDataSource.scanCalled, isTrue);
        expect(
          find.textContaining(
            'Đã đối chiếu ngày giỗ (2026-03-30): gửi 2 nhắc nhở.',
          ),
          findsOneWidget,
        );

        // Quick-create Đám giỗ event with prefill
        await tester.tap(
          find.byKey(const Key('create_anniversary_event_MEM_ANCESTOR_1')),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.byType(CreateEventSheet), findsOneWidget);
        expect(
          find.text('Đám giỗ Cụ Nguyễn Văn An (15/02 ÂL)'),
          findsOneWidget,
        );
        expect(find.text('15/02 Bính Ngọ'), findsOneWidget);
        expect(find.text('Nhà thờ Chi 1 - Nhánh Giáp'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Hides manual scan and create-event actions for plain ROLE_MEMBER',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final fakeDataSource = _FakeDeathAnniversaryDataSource();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              dualRbacSessionProvider.overrideWith(
                () => _FixedSessionNotifier(memberSession),
              ),
              deathAnniversaryRemoteDataSourceProvider.overrideWithValue(
                fakeDataSource,
              ),
            ],
            child: const MaterialApp(home: DeathAnniversaryScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Cụ Nguyễn Văn An'), findsOneWidget);
        expect(
          find.byKey(const Key('trigger_anniversary_scan_btn')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('create_anniversary_event_MEM_ANCESTOR_1')),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
