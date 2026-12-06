import 'dart:typed_data';

import 'package:familyfund_app/core/security/rbac_models.dart';
import 'package:familyfund_app/features/report/data/models/annual_fund_flow_report_models.dart';
import 'package:familyfund_app/features/report/data/repositories/annual_fund_flow_report_repository_impl.dart';
import 'package:familyfund_app/features/report/domain/repositories/annual_fund_flow_report_repository.dart';
import 'package:familyfund_app/features/report/presentation/screens/annual_fund_flow_report_screen.dart';
import 'package:familyfund_app/features/report/presentation/widgets/annual_fund_balance_line_chart_card.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAnnualFundFlowReportRepository
    implements AnnualFundFlowReportRepository {
  final List<AnnualFundFlowFiltersModel> recordedQueries = [];
  final List<String> exportedFormats = [];
  bool simulateInconsistency = false;

  @override
  Future<AnnualFundFlowReportModel> getAnnualFundFlow({
    AnnualFundFlowFiltersModel filters = const AnnualFundFlowFiltersModel(),
  }) async {
    recordedQueries.add(filters);

    final years = [
      const AnnualFundFlowYearModel(
        year: 2024,
        openingBalance: 0,
        eventSurplusTotal: 85000000,
        adjustmentTotal: 0,
        commonFundExpense: 22000000,
        totalIncome: 85000000,
        totalExpense: 22000000,
        closingBalance: 63000000,
        eventCount: 2,
        entryCount: 5,
        sealed: true,
        consistent: true,
      ),
      const AnnualFundFlowYearModel(
        year: 2025,
        openingBalance: 63000000,
        eventSurplusTotal: 112000000,
        adjustmentTotal: -2000000,
        commonFundExpense: 48000000,
        totalIncome: 112000000,
        totalExpense: 50000000,
        closingBalance: 125000000,
        eventCount: 3,
        entryCount: 8,
        sealed: true,
        consistent: true,
      ),
      AnnualFundFlowYearModel(
        year: 2026,
        openingBalance: 125000000,
        eventSurplusTotal: 94000000,
        adjustmentTotal: 0,
        commonFundExpense: 35000000,
        totalIncome: 94000000,
        totalExpense: 35000000,
        closingBalance: simulateInconsistency ? 180000000 : 184000000,
        eventCount: 2,
        entryCount: 6,
        sealed: false,
        consistent: !simulateInconsistency,
      ),
    ];

    final filteredYears = years.where((y) {
      if (filters.fromYear != null && y.year < filters.fromYear!) return false;
      if (filters.toYear != null && y.year > filters.toYear!) return false;
      return true;
    }).toList();

    const trend = [
      MonthlyFundBalancePointModel(
        period: '2024-03',
        year: 2024,
        month: 3,
        income: 52000000,
        expense: 0,
        closingBalance: 52000000,
      ),
      MonthlyFundBalancePointModel(
        period: '2024-11',
        year: 2024,
        month: 11,
        income: 33000000,
        expense: 22000000,
        closingBalance: 63000000,
      ),
      MonthlyFundBalancePointModel(
        period: '2025-06',
        year: 2025,
        month: 6,
        income: 68000000,
        expense: 30000000,
        closingBalance: 101000000,
      ),
      MonthlyFundBalancePointModel(
        period: '2025-12',
        year: 2025,
        month: 12,
        income: 44000000,
        expense: 20000000,
        closingBalance: 125000000,
      ),
      MonthlyFundBalancePointModel(
        period: '2026-04',
        year: 2026,
        month: 4,
        income: 94000000,
        expense: 35000000,
        closingBalance: 184000000,
      ),
    ];

    return AnnualFundFlowReportModel(
      generatedAt: DateTime(2026, 4, 20),
      filters: filters,
      summary: AnnualFundFlowSummaryModel(
        yearCount: filteredYears.length,
        openingBalance: filteredYears.isEmpty
            ? 0
            : filteredYears.first.openingBalance,
        totalIncome: filteredYears.fold(0.0, (s, y) => s + y.totalIncome),
        totalExpense: filteredYears.fold(0.0, (s, y) => s + y.totalExpense),
        eventSurplusTotal: filteredYears.fold(
          0.0,
          (s, y) => s + y.eventSurplusTotal,
        ),
        commonFundExpense: filteredYears.fold(
          0.0,
          (s, y) => s + y.commonFundExpense,
        ),
        closingBalance: filteredYears.isEmpty
            ? 0
            : filteredYears.last.closingBalance,
        consistent: !simulateInconsistency,
      ),
      years: filteredYears,
      balanceTrend: trend,
    );
  }

  @override
  Future<Uint8List> exportAnnualFundFlow({
    AnnualFundFlowFiltersModel filters = const AnnualFundFlowFiltersModel(),
    String format = 'xlsx',
  }) async {
    exportedFormats.add(format);
    return Uint8List.fromList([0x50, 0x4B, 0x03, 0x04]);
  }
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
    branchName: 'Chi 2',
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
  required _FakeAnnualFundFlowReportRepository repo,
  required DualRbacSessionNotifier Function() sessionBuilder,
  required Size viewportSize,
  SaveAnnualFundFlowFileCallback? onSaveFile,
  PrintAnnualFundFlowPdfCallback? onPrintPdf,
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
        annualFundFlowReportRepositoryProvider.overrideWithValue(repo),
        dualRbacSessionProvider.overrideWith(sessionBuilder),
      ],
      child: MaterialApp(
        home: AnnualFundFlowReportScreen(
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
    'Mobile (390x844) renders reconciliation banner, 4 KPIs, line chart, and yearly cards without overflow',
    (tester) async {
      final repo = _FakeAnnualFundFlowReportRepository();

      await _pumpReportScreen(
        tester,
        repo: repo,
        sessionBuilder: _ClanHeadSession.new,
        viewportSize: const Size(390, 844),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Sức Khỏe Tài Chính Dòng Họ'), findsOneWidget);
      expect(find.text('Khớp Sổ Cái Bất Biến (SHA-256)'), findsOneWidget);
      expect(find.text('Số Dư Quỹ Chung Hiện Tại'), findsOneWidget);
      expect(find.text('Tổng Thu Quỹ Chung'), findsOneWidget);
      expect(find.text('Tổng Chi Việc Lớn'), findsOneWidget);
      expect(find.text('Biến Động Ròng Quỹ'), findsOneWidget);
      expect(find.byType(AnnualFundBalanceLineChartCard), findsOneWidget);
      expect(find.text('Năm 2024'), findsOneWidget);
      expect(find.text('Năm 2026'), findsOneWidget);
    },
  );

  testWidgets(
    'Desktop (1440x900) renders balance sheet Table, selects monthly point on chart, and filters by year preset',
    (tester) async {
      final repo = _FakeAnnualFundFlowReportRepository();

      await _pumpReportScreen(
        tester,
        repo: repo,
        sessionBuilder: _ClanHeadSession.new,
        viewportSize: const Size(1440, 900),
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(Table), findsOneWidget);
      expect(find.text('TỔNG HỢP (3 NĂM)'), findsOneWidget);
      expect(find.text('Đã chốt sổ'), findsNWidgets(2));

      // Chọn mốc tháng trên biểu đồ đường
      await tester.ensureVisible(find.text('06/25'));
      await tester.tap(find.text('06/25'));
      await tester.pumpAndSettle();
      expect(find.text('Tháng 06/2025 (2025-06)'), findsOneWidget);
      expect(find.textContaining('Số dư cuối tháng:'), findsOneWidget);

      // Lọc nhanh theo 3 năm gần nhất
      await tester.ensureVisible(find.text('3 năm gần nhất'));
      await tester.tap(find.text('3 năm gần nhất'));
      await tester.pumpAndSettle();
      final currentYear = DateTime.now().year;
      expect(repo.recordedQueries.last.fromYear, currentYear - 2);
      expect(repo.recordedQueries.last.toYear, currentYear);
    },
  );

  testWidgets(
    'Inconsistent ledger year displays warning alert banner and Lệch sổ cái badge',
    (tester) async {
      final repo = _FakeAnnualFundFlowReportRepository()
        ..simulateInconsistency = true;

      await _pumpReportScreen(
        tester,
        repo: repo,
        sessionBuilder: _ClanHeadSession.new,
        viewportSize: const Size(1280, 900),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Phát Hiện Chênh Lệch Khớp Sổ Cái'), findsOneWidget);
      expect(find.text('Lệch sổ cái'), findsOneWidget);
      expect(find.text('Có chênh lệch'), findsOneWidget);
    },
  );

  testWidgets(
    'Export Excel, PDF, CSV and Print Report buttons call export endpoint',
    (tester) async {
      final repo = _FakeAnnualFundFlowReportRepository();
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
      await tester.tap(find.text('In Báo Cáo'));
      await tester.pumpAndSettle();

      expect(repo.exportedFormats, ['xlsx', 'pdf', 'csv', 'pdf']);
      expect(savedExtensions, ['xlsx', 'pdf', 'csv']);
      expect(savedMimeTypes, [
        MimeType.microsoftExcel,
        MimeType.pdf,
        MimeType.csv,
      ]);
      expect(printedJob, contains('Suc khoe tai chinh'));
    },
  );

  testWidgets(
    'RBAC: ROLE_BRANCH_HEAD is denied common-fund report and sees restricted view',
    (tester) async {
      final repo = _FakeAnnualFundFlowReportRepository();

      await _pumpReportScreen(
        tester,
        repo: repo,
        sessionBuilder: _BranchHeadSession.new,
        viewportSize: const Size(390, 844),
      );

      expect(tester.takeException(), isNull);
      expect(
        find.text('Phạm Vi Dành Cho Trưởng Tộc & Quản Trị Quỹ Chung'),
        findsOneWidget,
      );
      expect(find.text('Xem Báo Cáo Theo Nhánh'), findsOneWidget);
      expect(find.text('Xuất Excel'), findsNothing);
      expect(repo.recordedQueries, isEmpty);
    },
  );

  testWidgets(
    'RBAC: ROLE_MEMBER sees restricted view without calling repository',
    (tester) async {
      final repo = _FakeAnnualFundFlowReportRepository();

      await _pumpReportScreen(
        tester,
        repo: repo,
        sessionBuilder: _MemberSession.new,
        viewportSize: const Size(390, 844),
      );

      expect(tester.takeException(), isNull);
      expect(
        find.text('Phạm Vi Dành Cho Trưởng Tộc & Quản Trị Quỹ Chung'),
        findsOneWidget,
      );
      expect(find.text('Quay Về Đóng Góp'), findsOneWidget);
      expect(repo.recordedQueries, isEmpty);
    },
  );
}
