import 'dart:convert';

import 'package:familyfund_app/core/security/rbac_models.dart';
import 'package:familyfund_app/features/report/data/models/annual_fund_flow_report_models.dart';
import 'package:familyfund_app/features/report/presentation/utils/annual_fund_flow_pdf_fallback.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AnnualFundFlowReportModel & RBAC Tests (US-71)', () {
    test('fromJson parses multi-year balance sheet, chained balances, monthly trend, and inconsistency flag', () {
      final json = <String, dynamic>{
        'generatedAt': '2026-12-05T03:00:00Z',
        'filters': {'fromYear': 2025, 'toYear': 2026},
        'summary': {
          'yearCount': 2,
          'openingBalance': 10000000,
          'totalIncome': 9000000,
          'totalExpense': 4000000,
          'eventSurplusTotal': 9000000,
          'commonFundExpense': 3500000,
          'closingBalance': 14000000,
          'consistent': false,
        },
        'years': [
          {
            'year': 2025,
            'openingBalance': 10000000,
            'eventSurplusTotal': 5000000,
            'adjustmentTotal': 0,
            'commonFundExpense': 2000000,
            'totalIncome': 5000000,
            'totalExpense': 2000000,
            'closingBalance': 13000000,
            'eventCount': 1,
            'entryCount': 3,
            'sealed': true,
            'consistent': true,
          },
          {
            'year': 2026,
            'openingBalance': 13000000,
            'eventSurplusTotal': -1000000,
            'adjustmentTotal': -500000,
            'commonFundExpense': 1500000,
            'totalIncome': 4000000,
            'totalExpense': 2000000,
            'closingBalance': 14000000,
            'eventCount': 2,
            'entryCount': 4,
            'sealed': false,
            'consistent': false,
          },
        ],
        'balanceTrend': [
          {
            'period': '2025-06',
            'year': 2025,
            'month': 6,
            'income': 5000000,
            'expense': 0,
            'closingBalance': 15000000,
          },
          {
            'period': '2026-04',
            'year': 2026,
            'month': 4,
            'income': 4000000,
            'expense': 2000000,
            'closingBalance': 14000000,
          },
        ],
      };

      final report = AnnualFundFlowReportModel.fromJson(json);

      expect(report.filters.fromYear, 2025);
      expect(report.filters.toYear, 2026);
      expect(report.summary.yearCount, 2);
      expect(report.summary.openingBalance, 10000000);
      expect(report.summary.closingBalance, 14000000);
      expect(report.summary.netChange, 4000000);
      expect(report.summary.consistent, isFalse);

      expect(report.years.length, 2);
      expect(report.years[0].sealed, isTrue);
      expect(report.years[0].consistent, isTrue);
      expect(report.years[1].eventSurplusTotal, -1000000);
      expect(report.years[1].consistent, isFalse);
      expect(report.inconsistentYears.map((y) => y.year), [2026]);

      expect(report.balanceTrend.length, 2);
      expect(report.balanceTrend[0].shortPeriodLabel, '06/25');
      expect(report.balanceTrend[0].displayMonthYear, 'Tháng 06/2025');
    });

    test('handles empty ledger gracefully', () {
      final report = AnnualFundFlowReportModel.fromJson({
        'filters': <String, dynamic>{},
        'summary': {
          'yearCount': 0,
          'openingBalance': 0,
          'totalIncome': 0,
          'totalExpense': 0,
          'eventSurplusTotal': 0,
          'commonFundExpense': 0,
          'closingBalance': 0,
          'consistent': true,
        },
        'years': const <Map<String, dynamic>>[],
        'balanceTrend': const <Map<String, dynamic>>[],
      });

      expect(report.years, isEmpty);
      expect(report.balanceTrend, isEmpty);
      expect(report.summary.consistent, isTrue);
      expect(report.inconsistentYears, isEmpty);
    });

    test('AnnualFundFlowFiltersModel validates bounds and query params', () {
      const valid = AnnualFundFlowFiltersModel(fromYear: 2024, toYear: 2026);
      expect(valid.isValidRange, isTrue);
      expect(valid.hasActiveFilters, isTrue);
      expect(valid.toQueryParameters(format: 'pdf'), {
        'fromYear': 2024,
        'toYear': 2026,
        'format': 'pdf',
      });

      const inverted = AnnualFundFlowFiltersModel(fromYear: 2026, toYear: 2024);
      expect(inverted.isValidRange, isFalse);

      const outOfBounds = AnnualFundFlowFiltersModel(fromYear: 1850);
      expect(outOfBounds.isValidRange, isFalse);

      final cleared = valid.copyWith(clearFromYear: true);
      expect(cleared.fromYear, isNull);
      expect(cleared.toYear, 2026);
    });

    test(
      'RBAC: canViewAnnualFundFlowReport restricts to CLAN_HEAD and ADMIN',
      () {
        const clanHead = DualRbacSession(
          accountId: 'A1',
          memberId: 'M1',
          fullName: 'Trưởng Tộc',
          branchName: 'Chi Gốc',
          globalRoles: {SystemRole.roleClanHead},
        );
        const admin = DualRbacSession(
          accountId: 'A2',
          memberId: 'M2',
          fullName: 'Quản trị',
          branchName: 'Chi Gốc',
          globalRoles: {SystemRole.roleAdmin},
        );
        const branchHead = DualRbacSession(
          accountId: 'A3',
          memberId: 'M3',
          fullName: 'Trưởng Chi',
          branchName: 'Chi 2',
          managedBranchId: 'BR_2',
          globalRoles: {SystemRole.roleBranchHead},
        );
        const member = DualRbacSession(
          accountId: 'A4',
          memberId: 'M4',
          fullName: 'Thành viên',
          branchName: 'Chi 2',
          globalRoles: {SystemRole.roleMember},
        );

        expect(clanHead.canViewAnnualFundFlowReport, isTrue);
        expect(admin.canViewAnnualFundFlowReport, isTrue);
        expect(branchHead.canViewAnnualFundFlowReport, isFalse);
        expect(member.canViewAnnualFundFlowReport, isFalse);
      },
    );

    test('AnnualFundFlowPdfFallback builds PDF and CSV bytes', () async {
      const report = AnnualFundFlowReportModel(
        filters: AnnualFundFlowFiltersModel(fromYear: 2025, toYear: 2026),
        summary: AnnualFundFlowSummaryModel(
          yearCount: 2,
          openingBalance: 0,
          totalIncome: 15000000,
          totalExpense: 5000000,
          eventSurplusTotal: 15000000,
          commonFundExpense: 5000000,
          closingBalance: 10000000,
          consistent: true,
        ),
        years: [
          AnnualFundFlowYearModel(
            year: 2025,
            openingBalance: 0,
            eventSurplusTotal: 10000000,
            adjustmentTotal: 0,
            commonFundExpense: 2000000,
            totalIncome: 10000000,
            totalExpense: 2000000,
            closingBalance: 8000000,
            eventCount: 1,
            entryCount: 2,
            sealed: true,
            consistent: true,
          ),
          AnnualFundFlowYearModel(
            year: 2026,
            openingBalance: 8000000,
            eventSurplusTotal: 5000000,
            adjustmentTotal: 0,
            commonFundExpense: 3000000,
            totalIncome: 5000000,
            totalExpense: 3000000,
            closingBalance: 10000000,
            eventCount: 1,
            entryCount: 2,
            sealed: false,
            consistent: true,
          ),
        ],
        balanceTrend: [
          MonthlyFundBalancePointModel(
            period: '2025-06',
            year: 2025,
            month: 6,
            income: 10000000,
            expense: 2000000,
            closingBalance: 8000000,
          ),
        ],
      );

      final pdf = await AnnualFundFlowPdfFallback.buildPdf(report);
      expect(pdf.length, greaterThan(200));
      expect(String.fromCharCodes(pdf.take(5)), '%PDF-');

      final csv = AnnualFundFlowPdfFallback.buildCsv(report);
      final csvText = utf8.decode(csv);
      expect(csvText, contains('2025'));
      expect(csvText, contains('10000000'));
      expect(csvText, contains('Khớp sổ cái'));
    });
  });
}
