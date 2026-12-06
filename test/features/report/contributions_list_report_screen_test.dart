import 'dart:typed_data';

import 'package:familyfund_app/core/security/rbac_models.dart';
import 'package:familyfund_app/features/event/data/models/event_models.dart';
import 'package:familyfund_app/features/event/data/repositories/event_repository_impl.dart';
import 'package:familyfund_app/features/event/domain/repositories/event_repository.dart';
import 'package:familyfund_app/features/genealogy/data/models/branch_models.dart';
import 'package:familyfund_app/features/genealogy/presentation/providers/genealogy_providers.dart';
import 'package:familyfund_app/features/report/data/models/contributions_list_report_models.dart';
import 'package:familyfund_app/features/report/data/repositories/contributions_report_repository_impl.dart';
import 'package:familyfund_app/features/report/domain/repositories/contributions_report_repository.dart';
import 'package:familyfund_app/features/report/presentation/screens/contributions_list_report_screen.dart';
import 'package:familyfund_app/features/report/presentation/widgets/contributions_hall_presentation_view.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _RecordedQuery {
  final ContributionsReportFiltersModel filters;
  final int page;
  final int size;
  const _RecordedQuery(this.filters, this.page, this.size);
}

class _FakeContributionsReportRepository
    implements ContributionsReportRepository {
  final List<_RecordedQuery> recordedQueries = [];
  final List<String> exportedFormats = [];
  int totalElements = 25;
  int totalPages = 2;

  @override
  Future<ContributionsListReportModel> getContributionsList({
    ContributionsReportFiltersModel filters =
        const ContributionsReportFiltersModel(),
    int page = 0,
    int size = 20,
  }) async {
    recordedQueries.add(_RecordedQuery(filters, page, size));
    final allRows = [
      ContributionReportRowModel(
        contributionId: 'CTB_01',
        contributionDate: DateTime(2026, 4, 15, 9, 0),
        eventId: filters.eventId ?? 'EVT_2026_01',
        eventName: 'Đại Lễ Giỗ Tổ 2026',
        memberId: 'MEM_01',
        memberFullName: 'Ông Nguyễn Trọng Hoàng',
        branchId: filters.branchId ?? 'BR_CHI_1',
        branchName: 'Chi 1 - Ngành Trưởng',
        contributionType: 'Cash',
        cashAmount: 10000000,
        paymentMethod: 'BankTransfer',
        receiptNumber: 'PT-2026-001',
        totalMonetaryValue: 10000000,
      ),
      ContributionReportRowModel(
        contributionId: 'CTB_02',
        contributionDate: DateTime(2026, 4, 16, 10, 0),
        eventId: filters.eventId ?? 'EVT_2026_01',
        eventName: 'Đại Lễ Giỗ Tổ 2026',
        memberId: 'MEM_02',
        memberFullName: 'Bà Trần Thị Ngọc',
        branchId: filters.branchId ?? 'BR_CHI_2',
        branchName: 'Chi 2 - Phái Giữa',
        contributionType: 'InKind',
        receiptNumber: 'HV-2026-002',
        itemName: 'Bộ Lư Đồng Ngũ Sự',
        quantity: 1,
        unit: 'bộ',
        estimatedValue: 8500000,
        convertedMonetaryValue: 8500000,
        conversionMethod: 'Invoice',
        inKindStatus: 'AddedToCommonAssets',
        totalMonetaryValue: 8500000,
      ),
    ];

    final filtered = allRows.where((r) {
      if (filters.type != null &&
          r.contributionType.toLowerCase() != filters.type!.toLowerCase()) {
        return false;
      }
      return true;
    }).toList();

    return ContributionsListReportModel(
      generatedAt: DateTime(2026, 4, 20, 10, 0),
      filters: filters,
      summary: const ContributionsReportSummaryModel(
        contributionCount: 25,
        cashCount: 15,
        inKindCount: 10,
        cashTotal: 50000000,
        inKindTotal: 18500000,
        grandTotal: 68500000,
      ),
      rows: filtered,
      page: ContributionsReportPageMetaModel(
        page: page,
        size: size,
        totalElements: totalElements,
        totalPages: totalPages,
      ),
    );
  }

  @override
  Future<Uint8List> exportContributionsList({
    ContributionsReportFiltersModel filters =
        const ContributionsReportFiltersModel(),
    String format = 'xlsx',
  }) async {
    exportedFormats.add(format);
    return Uint8List.fromList([0x50, 0x4B, 0x03, 0x04]);
  }
}

class _StubEventRepository implements EventRepository {
  @override
  Future<List<EventModel>> getEvents() async => [
    EventModel(
      eventId: 'EVT_2026_01',
      eventName: 'Đại Lễ Giỗ Tổ 2026',
      eventDatetime: DateTime(2026, 4, 18),
      createdAt: DateTime(2026, 3, 1),
      updatedAt: DateTime(2026, 3, 1),
      location: 'Từ Đường Đại Tộc',
      status: 'Ongoing',
    ),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ClanHeadSession extends DualRbacSessionNotifier {
  @override
  DualRbacSession build() => const DualRbacSession(
    accountId: 'ACC_CH',
    memberId: 'MEM_CH',
    fullName: 'Trưởng Tộc',
    branchName: 'Chi Gốc',
    globalRoles: {SystemRole.roleClanHead},
  );
}

class _BranchHeadSession extends DualRbacSessionNotifier {
  @override
  DualRbacSession build() => const DualRbacSession(
    accountId: 'ACC_BH',
    memberId: 'MEM_BH',
    fullName: 'Trưởng Chi 2',
    branchName: 'Chi 2 - Phái Giữa',
    managedBranchId: 'BR_CHI_2',
    globalRoles: {SystemRole.roleBranchHead},
  );
}

class _MemberSession extends DualRbacSessionNotifier {
  @override
  DualRbacSession build() => const DualRbacSession(
    accountId: 'ACC_MEM',
    memberId: 'MEM_PLAIN',
    fullName: 'Thành Viên',
    branchName: 'Chi 2',
    globalRoles: {SystemRole.roleMember},
  );
}

Future<void> _pumpReportScreen(
  WidgetTester tester, {
  required _FakeContributionsReportRepository repo,
  required DualRbacSessionNotifier Function() sessionBuilder,
  required Size viewportSize,
  SaveContributionsReportFileCallback? onSaveFile,
  PrintContributionsReportPdfCallback? onPrintPdf,
}) async {
  tester.view.physicalSize = viewportSize;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        contributionsReportRepositoryProvider.overrideWithValue(repo),
        eventRepositoryProvider.overrideWithValue(_StubEventRepository()),
        branchTreeProvider.overrideWith(
          (ref) async => const BranchTreeNodeDto(
            branchId: 'BR_ROOT',
            clanId: 'CLAN_01',
            branchName: 'Chi Gốc',
            clanName: 'Gia Tộc Việt',
            generationLevel: 1,
            memberCount: 50,
            children: [
              BranchTreeNodeDto(
                branchId: 'BR_CHI_1',
                clanId: 'CLAN_01',
                branchName: 'Chi 1 - Ngành Trưởng',
                clanName: 'Gia Tộc Việt',
                generationLevel: 2,
                memberCount: 25,
              ),
              BranchTreeNodeDto(
                branchId: 'BR_CHI_2',
                clanId: 'CLAN_01',
                branchName: 'Chi 2 - Phái Giữa',
                clanName: 'Gia Tộc Việt',
                generationLevel: 2,
                memberCount: 25,
              ),
            ],
          ),
        ),
        dualRbacSessionProvider.overrideWith(sessionBuilder),
      ],
      child: MaterialApp(
        home: ContributionsListReportScreen(
          initialEventId: 'EVT_2026_01',
          onSaveFile: onSaveFile,
          onPrintPdf: onPrintPdf,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Mobile (390x844) renders summary KPIs and contribution cards without overflow',
    (tester) async {
      final repo = _FakeContributionsReportRepository();

      await _pumpReportScreen(
        tester,
        repo: repo,
        sessionBuilder: _ClanHeadSession.new,
        viewportSize: const Size(390, 844),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Bảng Kê Công Đức & Đóng Góp'), findsOneWidget);
      expect(find.text('Tổng Thu Tiền Mặt'), findsOneWidget);
      expect(find.text('Tổng Quy Đổi Hiện Vật'), findsOneWidget);
      expect(find.text('Tổng Cộng Công Đức'), findsOneWidget);
      expect(find.textContaining('Ông Nguyễn Trọng Hoàng'), findsOneWidget);
      expect(find.textContaining('Bà Trần Thị Ngọc'), findsOneWidget);
      expect(find.text('Nhập tài sản chung'), findsOneWidget);
    },
  );

  testWidgets(
    'Desktop (1440x900) renders ceremonial Table, filters by type, paginates, and switches to Hall Presentation mode',
    (tester) async {
      final repo = _FakeContributionsReportRepository();

      await _pumpReportScreen(
        tester,
        repo: repo,
        sessionBuilder: _ClanHeadSession.new,
        viewportSize: const Size(1440, 900),
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(Table), findsOneWidget);
      expect(find.text('TỔNG HỢP (25 PHIẾU)'), findsOneWidget);

      // Lọc theo Hiện vật
      await tester.tap(find.text('Hiện vật'));
      await tester.pumpAndSettle();
      expect(repo.recordedQueries.last.filters.type, 'InKind');
      expect(find.text('Ông Nguyễn Trọng Hoàng'), findsNothing);
      expect(find.text('Bà Trần Thị Ngọc'), findsOneWidget);

      // Quay lại Tất cả và chuyển sang Trang 2
      await tester.tap(find.text('Tất cả'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Sau'));
      await tester.tap(find.text('Sau'));
      await tester.pumpAndSettle();
      expect(repo.recordedQueries.last.page, 1);

      // Bật chế độ Trình Chiếu Từ Đường
      await tester.tap(find.text('Trình Chiếu Từ Đường').first);
      await tester.pumpAndSettle();
      expect(find.byType(ContributionsHallPresentationView), findsOneWidget);
      expect(find.text('BẢNG VÀNG CÔNG ĐỨC'), findsOneWidget);
      expect(find.text('TỔNG CÔNG ĐỨC'), findsOneWidget);

      // Thoát chế độ trình chiếu
      await tester.tap(find.text('Thoát Trình Chiếu'));
      await tester.pumpAndSettle();
      expect(find.byType(ContributionsHallPresentationView), findsNothing);
    },
  );

  testWidgets(
    'Export Excel, PDF, CSV and Print Bulletin buttons call export endpoint',
    (tester) async {
      final repo = _FakeContributionsReportRepository();
      final savedExtensions = <String>[];
      final savedMimeTypes = <MimeType>[];
      String? printedJob;

      await _pumpReportScreen(
        tester,
        repo: repo,
        sessionBuilder: _ClanHeadSession.new,
        viewportSize: const Size(1280, 900),
        onSaveFile: (bytes, name, ext, mimeType) async {
          savedExtensions.add(ext);
          savedMimeTypes.add(mimeType);
        },
        onPrintPdf: (bytes, jobName) async {
          printedJob = jobName;
        },
      );

      await tester.tap(find.text('Xuất Excel'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xuất PDF'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Xuất CSV'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('In Bảng Tin'));
      await tester.pumpAndSettle();

      expect(repo.exportedFormats, ['xlsx', 'pdf', 'csv', 'pdf']);
      expect(savedExtensions, ['xlsx', 'pdf', 'csv']);
      expect(savedMimeTypes, [
        MimeType.microsoftExcel,
        MimeType.pdf,
        MimeType.csv,
      ]);
      expect(printedJob, contains('Đại Lễ Giỗ Tổ 2026'));
    },
  );

  testWidgets(
    'RBAC: ROLE_BRANCH_HEAD scopes automatically to managedBranchId',
    (tester) async {
      final repo = _FakeContributionsReportRepository();

      await _pumpReportScreen(
        tester,
        repo: repo,
        sessionBuilder: _BranchHeadSession.new,
        viewportSize: const Size(1024, 800),
      );

      expect(tester.takeException(), isNull);
      expect(repo.recordedQueries.last.filters.branchId, 'BR_CHI_2');
      expect(find.text('Phạm vi Trưởng chi'), findsOneWidget);
    },
  );

  testWidgets(
    'RBAC: ROLE_MEMBER sees restricted view with link to personal history',
    (tester) async {
      final repo = _FakeContributionsReportRepository();

      await _pumpReportScreen(
        tester,
        repo: repo,
        sessionBuilder: _MemberSession.new,
        viewportSize: const Size(390, 844),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Phạm Vi Dành Cho Quản Lý Quỹ Họ'), findsOneWidget);
      expect(find.text('Xem Đóng Góp Của Tôi'), findsOneWidget);
      expect(find.text('Trình Chiếu Từ Đường'), findsNothing);
      expect(repo.recordedQueries, isEmpty);
    },
  );
}
