import 'dart:typed_data';

import 'package:familyfund_app/core/security/rbac_models.dart';
import 'package:familyfund_app/features/event/data/models/event_models.dart';
import 'package:familyfund_app/features/event/data/repositories/event_repository_impl.dart';
import 'package:familyfund_app/features/event/domain/repositories/event_repository.dart';
import 'package:familyfund_app/features/genealogy/data/models/branch_models.dart';
import 'package:familyfund_app/features/genealogy/presentation/providers/genealogy_providers.dart';
import 'package:familyfund_app/features/report/data/models/branch_contributions_report_models.dart';
import 'package:familyfund_app/features/report/data/repositories/branch_contributions_report_repository_impl.dart';
import 'package:familyfund_app/features/report/domain/repositories/branch_contributions_report_repository.dart';
import 'package:familyfund_app/features/report/presentation/screens/branch_contributions_report_screen.dart';
import 'package:familyfund_app/features/report/presentation/widgets/branch_comparison_bar_chart_card.dart';
import 'package:familyfund_app/features/report/presentation/widgets/branch_hierarchy_contribution_table.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeBranchContributionsReportRepository
    implements BranchContributionsReportRepository {
  final List<BranchContributionsFiltersModel> recordedQueries = [];
  final List<String> exportedFormats = [];

  @override
  Future<BranchContributionsReportModel> getBranchContributions({
    BranchContributionsFiltersModel filters =
        const BranchContributionsFiltersModel(),
  }) async {
    recordedQueries.add(filters);

    if (filters.branchId == 'BR_CHI_1') {
      return BranchContributionsReportModel(
        generatedAt: DateTime(2026, 4, 20, 10, 0),
        filters: filters.copyWith(eventName: 'Đại Lễ Giỗ Tổ 2026'),
        summary: const BranchContributionsSummaryModel(
          branchCount: 2,
          contributingBranchCount: 2,
          clanCashAmount: 30000000,
          clanInKindAmount: 5000000,
          clanTotalAmount: 35000000,
          averagePerBranch: 17500000,
          topBranchId: 'BR_CHI_1',
          topBranchName: 'Chi 1 - Ngành Trưởng',
          topBranchAmount: 35000000,
        ),
        branches: const [
          BranchContributionRowModel(
            branchId: 'BR_CHI_1',
            branchName: 'Chi 1 - Ngành Trưởng',
            parentBranchId: 'BR_ROOT',
            generationLevel: 2,
            depth: 0,
            leaf: false,
            childBranchCount: 1,
            directMemberCount: 15,
            directContributingMemberCount: 9,
            directContributionCount: 11,
            directCashAmount: 18000000,
            directInKindAmount: 2000000,
            directTotalAmount: 20000000,
            descendantsCashAmount: 12000000,
            descendantsInKindAmount: 3000000,
            descendantsTotalAmount: 15000000,
            recursiveCashAmount: 30000000,
            recursiveInKindAmount: 5000000,
            recursiveTotalAmount: 35000000,
            sharePercent: 100.0,
            rank: 1,
          ),
          BranchContributionRowModel(
            branchId: 'BR_1A',
            branchName: 'Nhánh 1A - Phái Đông',
            parentBranchId: 'BR_CHI_1',
            generationLevel: 3,
            depth: 1,
            leaf: true,
            childBranchCount: 0,
            directMemberCount: 10,
            directContributingMemberCount: 5,
            directContributionCount: 6,
            directCashAmount: 12000000,
            directInKindAmount: 3000000,
            directTotalAmount: 15000000,
            descendantsCashAmount: 0,
            descendantsInKindAmount: 0,
            descendantsTotalAmount: 0,
            recursiveCashAmount: 12000000,
            recursiveInKindAmount: 3000000,
            recursiveTotalAmount: 15000000,
            sharePercent: 42.86,
            rank: 2,
          ),
        ],
      );
    }

    if (filters.branchId == 'BR_CHI_2') {
      return BranchContributionsReportModel(
        generatedAt: DateTime(2026, 4, 20, 10, 0),
        filters: filters.copyWith(scopedToOwner: true),
        summary: const BranchContributionsSummaryModel(
          branchCount: 1,
          contributingBranchCount: 1,
          clanCashAmount: 20000000,
          clanInKindAmount: 5000000,
          clanTotalAmount: 25000000,
          averagePerBranch: 25000000,
          topBranchId: 'BR_CHI_2',
          topBranchName: 'Chi 2 - Phái Giữa',
          topBranchAmount: 25000000,
        ),
        branches: const [
          BranchContributionRowModel(
            branchId: 'BR_CHI_2',
            branchName: 'Chi 2 - Phái Giữa',
            parentBranchId: 'BR_ROOT',
            generationLevel: 2,
            depth: 0,
            leaf: true,
            childBranchCount: 0,
            directMemberCount: 20,
            directContributingMemberCount: 10,
            directContributionCount: 12,
            directCashAmount: 20000000,
            directInKindAmount: 5000000,
            directTotalAmount: 25000000,
            descendantsCashAmount: 0,
            descendantsInKindAmount: 0,
            descendantsTotalAmount: 0,
            recursiveCashAmount: 20000000,
            recursiveInKindAmount: 5000000,
            recursiveTotalAmount: 25000000,
            sharePercent: 100.0,
            rank: 1,
          ),
        ],
      );
    }

    return BranchContributionsReportModel(
      generatedAt: DateTime(2026, 4, 20, 10, 0),
      filters: filters.copyWith(eventName: 'Đại Lễ Giỗ Tổ 2026'),
      summary: const BranchContributionsSummaryModel(
        branchCount: 4,
        contributingBranchCount: 4,
        clanCashAmount: 50000000,
        clanInKindAmount: 10000000,
        clanTotalAmount: 60000000,
        averagePerBranch: 15000000,
        topBranchId: 'BR_CHI_1',
        topBranchName: 'Chi 1 - Ngành Trưởng',
        topBranchAmount: 35000000,
      ),
      branches: const [
        BranchContributionRowModel(
          branchId: 'BR_CHI_1',
          branchName: 'Chi 1 - Ngành Trưởng',
          parentBranchId: null,
          generationLevel: 2,
          depth: 0,
          leaf: false,
          childBranchCount: 1,
          directMemberCount: 15,
          directContributingMemberCount: 9,
          directContributionCount: 11,
          directCashAmount: 18000000,
          directInKindAmount: 2000000,
          directTotalAmount: 20000000,
          descendantsCashAmount: 12000000,
          descendantsInKindAmount: 3000000,
          descendantsTotalAmount: 15000000,
          recursiveCashAmount: 30000000,
          recursiveInKindAmount: 5000000,
          recursiveTotalAmount: 35000000,
          sharePercent: 58.33,
          rank: 1,
        ),
        BranchContributionRowModel(
          branchId: 'BR_CHI_2',
          branchName: 'Chi 2 - Phái Giữa',
          parentBranchId: null,
          generationLevel: 2,
          depth: 0,
          leaf: true,
          childBranchCount: 0,
          directMemberCount: 20,
          directContributingMemberCount: 10,
          directContributionCount: 12,
          directCashAmount: 12000000,
          directInKindAmount: 2000000,
          directTotalAmount: 14000000,
          descendantsCashAmount: 0,
          descendantsInKindAmount: 0,
          descendantsTotalAmount: 0,
          recursiveCashAmount: 12000000,
          recursiveInKindAmount: 2000000,
          recursiveTotalAmount: 14000000,
          sharePercent: 23.33,
          rank: 3,
        ),
        BranchContributionRowModel(
          branchId: 'BR_1A',
          branchName: 'Nhánh 1A - Phái Đông',
          parentBranchId: 'BR_CHI_1',
          generationLevel: 3,
          depth: 1,
          leaf: true,
          childBranchCount: 0,
          directMemberCount: 10,
          directContributingMemberCount: 5,
          directContributionCount: 6,
          directCashAmount: 12000000,
          directInKindAmount: 3000000,
          directTotalAmount: 15000000,
          descendantsCashAmount: 0,
          descendantsInKindAmount: 0,
          descendantsTotalAmount: 0,
          recursiveCashAmount: 12000000,
          recursiveInKindAmount: 3000000,
          recursiveTotalAmount: 15000000,
          sharePercent: 25.00,
          rank: 2,
        ),
        BranchContributionRowModel(
          branchId: 'BR_CHI_3',
          branchName: 'Chi 3 - Ngành Út',
          parentBranchId: null,
          generationLevel: 2,
          depth: 0,
          leaf: true,
          childBranchCount: 0,
          directMemberCount: 14,
          directContributingMemberCount: 6,
          directContributionCount: 7,
          directCashAmount: 8000000,
          directInKindAmount: 3000000,
          directTotalAmount: 11000000,
          descendantsCashAmount: 0,
          descendantsInKindAmount: 0,
          descendantsTotalAmount: 0,
          recursiveCashAmount: 8000000,
          recursiveInKindAmount: 3000000,
          recursiveTotalAmount: 11000000,
          sharePercent: 18.33,
          rank: 4,
        ),
      ],
    );
  }

  @override
  Future<Uint8List> exportBranchContributions({
    BranchContributionsFiltersModel filters =
        const BranchContributionsFiltersModel(),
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

Future<void> _pumpBranchReportScreen(
  WidgetTester tester, {
  required _FakeBranchContributionsReportRepository repo,
  required DualRbacSessionNotifier Function() sessionBuilder,
  required Size viewportSize,
  SaveBranchReportFileCallback? onSaveFile,
  PrintBranchReportPdfCallback? onPrintPdf,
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
        branchContributionsReportRepositoryProvider.overrideWithValue(repo),
        eventRepositoryProvider.overrideWithValue(_StubEventRepository()),
        branchTreeProvider.overrideWith(
          (ref) async => const BranchTreeNodeDto(
            branchId: 'BR_ROOT',
            clanId: 'CLAN_01',
            branchName: 'Chi Gốc',
            clanName: 'Gia Tộc Việt',
            generationLevel: 1,
            memberCount: 59,
            children: [
              BranchTreeNodeDto(
                branchId: 'BR_CHI_1',
                clanId: 'CLAN_01',
                branchName: 'Chi 1 - Ngành Trưởng',
                clanName: 'Gia Tộc Việt',
                generationLevel: 2,
                memberCount: 25,
                children: [
                  BranchTreeNodeDto(
                    branchId: 'BR_1A',
                    clanId: 'CLAN_01',
                    branchName: 'Nhánh 1A - Phái Đông',
                    clanName: 'Gia Tộc Việt',
                    generationLevel: 3,
                    memberCount: 10,
                  ),
                ],
              ),
              BranchTreeNodeDto(
                branchId: 'BR_CHI_2',
                clanId: 'CLAN_01',
                branchName: 'Chi 2 - Phái Giữa',
                clanName: 'Gia Tộc Việt',
                generationLevel: 2,
                memberCount: 20,
              ),
              BranchTreeNodeDto(
                branchId: 'BR_CHI_3',
                clanId: 'CLAN_01',
                branchName: 'Chi 3 - Ngành Út',
                clanName: 'Gia Tộc Việt',
                generationLevel: 2,
                memberCount: 14,
              ),
            ],
          ),
        ),
        dualRbacSessionProvider.overrideWith(sessionBuilder),
      ],
      child: MaterialApp(
        home: BranchContributionsReportScreen(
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
    'Mobile (390x844) renders KPIs, stacked bar chart, and hierarchy cards without overflow',
    (tester) async {
      final repo = _FakeBranchContributionsReportRepository();

      await _pumpBranchReportScreen(
        tester,
        repo: repo,
        sessionBuilder: _ClanHeadSession.new,
        viewportSize: const Size(390, 844),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Báo Cáo Đóng Góp Theo Nhánh'), findsOneWidget);
      expect(find.text('Tổng Đóng Góp Phạm Vi'), findsOneWidget);
      expect(find.text('Chi Nhánh Dẫn Đầu'), findsOneWidget);
      expect(find.text('Chi Nhánh Tham Gia'), findsOneWidget);
      expect(find.text('Bình Quân Mỗi Chi'), findsOneWidget);
      expect(find.byType(BranchComparisonBarChartCard), findsOneWidget);
      expect(find.byType(BranchHierarchyContributionTable), findsOneWidget);
      expect(find.text('Nhánh 1A - Phái Đông'), findsOneWidget);
    },
  );

  testWidgets(
    'Desktop (1440x900) interacts with chart modes/selection, hierarchy collapse, ranking view, and subtree drill-down',
    (tester) async {
      final repo = _FakeBranchContributionsReportRepository();

      await _pumpBranchReportScreen(
        tester,
        repo: repo,
        sessionBuilder: _ClanHeadSession.new,
        viewportSize: const Size(1440, 900),
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(Table), findsOneWidget);
      expect(find.text('TỔNG PHẠM VI (4 NHÁNH)'), findsOneWidget);

      // Chart metric mode & scope mode switches
      await tester.tap(find.text('Tiền mặt & Hiện vật'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(BranchComparisonBarChartCard),
          matching: find.text('Hiện vật quy đổi'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Tất cả cành nhánh'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(BranchComparisonBarChartCard),
          matching: find.text('Nhánh 1A - Phái Đông'),
        ),
        findsOneWidget,
      );

      // Tap a bar column inside chart to inspect breakdown panel
      await tester.tap(
        find.descendant(
          of: find.byType(BranchComparisonBarChartCard),
          matching: find.text('Chi 1 - Ngành Trưởng'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(BranchComparisonBarChartCard),
          matching: find.textContaining('#1 • Chi 1 - Ngành Trưởng'),
        ),
        findsOneWidget,
      );

      // Table view: collapse Chi 1 hides Nhánh 1A
      final tableFinder = find.byType(BranchHierarchyContributionTable);
      expect(
        find.descendant(
          of: tableFinder,
          matching: find.text('Nhánh 1A - Phái Đông'),
        ),
        findsOneWidget,
      );
      await tester.ensureVisible(
        find.descendant(
          of: tableFinder,
          matching: find.byIcon(Icons.expand_more_rounded),
        ),
      );
      await tester.tap(
        find.descendant(
          of: tableFinder,
          matching: find.byIcon(Icons.expand_more_rounded),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: tableFinder,
          matching: find.text('Nhánh 1A - Phái Đông'),
        ),
        findsNothing,
      );

      // Re-expand Chi 1 brings Nhánh 1A back
      await tester.tap(
        find.descendant(
          of: tableFinder,
          matching: find.byIcon(Icons.chevron_right_rounded),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: tableFinder,
          matching: find.text('Nhánh 1A - Phái Đông'),
        ),
        findsOneWidget,
      );

      // Switch table to Ranking mode & back
      await tester.ensureVisible(find.text('Bảng xếp hạng'));
      await tester.tap(find.text('Bảng xếp hạng'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Phân cấp cành nhánh'));
      await tester.pumpAndSettle();

      // Drill-down into Chi 1 subtree
      await tester.tap(
        find.descendant(
          of: tableFinder,
          matching: find.byIcon(Icons.subdirectory_arrow_right_rounded),
        ),
      );
      await tester.pumpAndSettle();
      expect(repo.recordedQueries.last.branchId, 'BR_CHI_1');
      expect(
        find.textContaining('Đang xem phạm vi cây nhánh:'),
        findsOneWidget,
      );

      // Reset subtree scope back to entire clan
      await tester.ensureVisible(find.text('Xem toàn dòng họ'));
      await tester.tap(find.text('Xem toàn dòng họ'));
      await tester.pumpAndSettle();
      expect(repo.recordedQueries.last.branchId, isNull);
    },
  );

  testWidgets(
    'Export Excel, PDF, CSV and Print Report buttons call export endpoint',
    (tester) async {
      final repo = _FakeBranchContributionsReportRepository();
      final savedExtensions = <String>[];
      final savedMimeTypes = <MimeType>[];
      String? printedJob;

      await _pumpBranchReportScreen(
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
      await tester.tap(find.text('In Báo Cáo'));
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
      final repo = _FakeBranchContributionsReportRepository();

      await _pumpBranchReportScreen(
        tester,
        repo: repo,
        sessionBuilder: _BranchHeadSession.new,
        viewportSize: const Size(1024, 800),
      );

      expect(tester.takeException(), isNull);
      expect(repo.recordedQueries.last.branchId, 'BR_CHI_2');
      expect(find.text('Phạm vi Trưởng chi'), findsOneWidget);
      expect(find.text('Chi 2 - Phái Giữa (và nhánh con)'), findsOneWidget);
    },
  );

  testWidgets(
    'RBAC: ROLE_MEMBER sees restricted view with link to personal history',
    (tester) async {
      final repo = _FakeBranchContributionsReportRepository();

      await _pumpBranchReportScreen(
        tester,
        repo: repo,
        sessionBuilder: _MemberSession.new,
        viewportSize: const Size(390, 844),
      );

      expect(tester.takeException(), isNull);
      expect(
        find.text('Phạm Vi Dành Cho Trưởng Tộc & Trưởng Chi'),
        findsOneWidget,
      );
      expect(find.text('Xem Đóng Góp Của Tôi'), findsOneWidget);
      expect(find.text('Xuất Excel'), findsNothing);
      expect(repo.recordedQueries, isEmpty);
    },
  );
}
