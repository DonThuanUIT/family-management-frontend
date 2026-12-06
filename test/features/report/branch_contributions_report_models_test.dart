import 'dart:convert';

import 'package:familyfund_app/core/security/rbac_models.dart';
import 'package:familyfund_app/features/report/data/models/branch_contributions_report_models.dart';
import 'package:familyfund_app/features/report/presentation/utils/branch_contributions_pdf_fallback.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('BranchContributionsReportModel & RBAC Tests (US-69)', () {
    test('fromJson parses 3-level hierarchy, summary KPIs, filters, ties rank, and ordering', () {
      final json = <String, dynamic>{
        'generatedAt': '2026-04-20T10:30:00Z',
        'filters': {
          'eventId': 'EVT_2026_01',
          'eventName': 'Đại Lễ Giỗ Tổ 2026',
          'year': 2026,
          'branchId': null,
          'scopedToOwner': false,
        },
        'summary': {
          'branchCount': 4,
          'contributingBranchCount': 3,
          'clanCashAmount': 60000000,
          'clanInKindAmount': 15000000,
          'clanTotalAmount': 75000000,
          'averagePerBranch': 18750000,
          'topBranchId': 'BR_ROOT',
          'topBranchName': 'Chi Gốc Đại Tôn',
          'topBranchAmount': 75000000,
        },
        'branches': [
          {
            'branchId': 'BR_1A',
            'branchName': 'Nhánh 1A - Phái Đông',
            'parentBranchId': 'BR_CHI_1',
            'generationLevel': 3,
            'depth': 2,
            'leaf': true,
            'childBranchCount': 0,
            'directMemberCount': 10,
            'directContributingMemberCount': 5,
            'directContributionCount': 6,
            'directCashAmount': 15000000,
            'directInKindAmount': 5000000,
            'directTotalAmount': 20000000,
            'descendantsCashAmount': 0,
            'descendantsInKindAmount': 0,
            'descendantsTotalAmount': 0,
            'recursiveCashAmount': 15000000,
            'recursiveInKindAmount': 5000000,
            'recursiveTotalAmount': 20000000,
            'sharePercent': 26.67,
            'rank': 3,
          },
          {
            'branchId': 'BR_ROOT',
            'branchName': 'Chi Gốc Đại Tôn',
            'parentBranchId': null,
            'generationLevel': 1,
            'depth': 0,
            'leaf': false,
            'childBranchCount': 2,
            'directMemberCount': 15,
            'directContributingMemberCount': 10,
            'directContributionCount': 12,
            'directCashAmount': 20000000,
            'directInKindAmount': 5000000,
            'directTotalAmount': 25000000,
            'descendantsCashAmount': 40000000,
            'descendantsInKindAmount': 10000000,
            'descendantsTotalAmount': 50000000,
            'recursiveCashAmount': 60000000,
            'recursiveInKindAmount': 15000000,
            'recursiveTotalAmount': 75000000,
            'sharePercent': 100.0,
            'rank': 1,
          },
          {
            'branchId': 'BR_CHI_2',
            'branchName': 'Chi 2 - Phái Giữa',
            'parentBranchId': 'BR_ROOT',
            'generationLevel': 2,
            'depth': 1,
            'leaf': true,
            'childBranchCount': 0,
            'directMemberCount': 18,
            'directContributingMemberCount': 8,
            'directContributionCount': 8,
            'directCashAmount': 20000000,
            'directInKindAmount': 5000000,
            'directTotalAmount': 25000000,
            'descendantsCashAmount': 0,
            'descendantsInKindAmount': 0,
            'descendantsTotalAmount': 0,
            'recursiveCashAmount': 20000000,
            'recursiveInKindAmount': 5000000,
            'recursiveTotalAmount': 25000000,
            'sharePercent': 33.33,
            'rank': 2,
          },
          {
            'branchId': 'BR_CHI_1',
            'branchName': 'Chi 1 - Ngành Trưởng',
            'parentBranchId': 'BR_ROOT',
            'generationLevel': 2,
            'depth': 1,
            'leaf': false,
            'childBranchCount': 1,
            'directMemberCount': 12,
            'directContributingMemberCount': 4,
            'directContributionCount': 4,
            'directCashAmount': 5000000,
            'directInKindAmount': 0,
            'directTotalAmount': 5000000,
            'descendantsCashAmount': 15000000,
            'descendantsInKindAmount': 5000000,
            'descendantsTotalAmount': 20000000,
            'recursiveCashAmount': 20000000,
            'recursiveInKindAmount': 5000000,
            'recursiveTotalAmount': 25000000,
            'sharePercent': 33.33,
            'rank': 2,
          },
        ],
      };

      final report = BranchContributionsReportModel.fromJson(json);

      expect(report.filters.eventId, 'EVT_2026_01');
      expect(report.filters.eventName, 'Đại Lễ Giỗ Tổ 2026');
      expect(report.filters.year, 2026);
      expect(report.filters.hasActiveFilters, isTrue);

      expect(report.summary.branchCount, 4);
      expect(report.summary.contributingBranchCount, 3);
      expect(report.summary.participationRate, 0.75);
      expect(report.summary.clanTotalAmount, 75000000);
      expect(report.summary.topBranchId, 'BR_ROOT');

      expect(report.hasMultiLevelHierarchy, isTrue);
      expect(report.topLevelBranches.map((b) => b.branchId), ['BR_ROOT']);

      // Ties in rank=2 and amount=25M sort alphabetically (Chi 1 before Chi 2),
      // and Chi 1's child BR_1A follows immediately in DFS hierarchy order.
      final hierarchyIds = report
          .buildHierarchyOrder()
          .map((b) => b.branchId)
          .toList();
      expect(hierarchyIds, ['BR_ROOT', 'BR_CHI_1', 'BR_1A', 'BR_CHI_2']);
    });

    test('handles empty clan gracefully', () {
      final report = BranchContributionsReportModel.fromJson({
        'filters': <String, dynamic>{},
        'summary': {
          'branchCount': 0,
          'contributingBranchCount': 0,
          'clanCashAmount': 0,
          'clanInKindAmount': 0,
          'clanTotalAmount': 0,
          'averagePerBranch': 0,
          'topBranchAmount': 0,
        },
        'branches': const <Map<String, dynamic>>[],
      });

      expect(report.branches, isEmpty);
      expect(report.topLevelBranches, isEmpty);
      expect(report.buildHierarchyOrder(), isEmpty);
      expect(report.hasMultiLevelHierarchy, isFalse);
      expect(report.summary.participationRate, 0.0);
    });

    test('filters toQueryParameters and copyWith clear flags work cleanly', () {
      const base = BranchContributionsFiltersModel(
        eventId: 'EVT_01',
        year: 2026,
        branchId: 'BR_CHI_1',
      );
      expect(base.toQueryParameters(format: 'xlsx'), {
        'eventId': 'EVT_01',
        'year': 2026,
        'branchId': 'BR_CHI_1',
        'format': 'xlsx',
      });

      final cleared = base.copyWith(clearYear: true, clearBranchId: true);
      expect(cleared.eventId, 'EVT_01');
      expect(cleared.year, isNull);
      expect(cleared.branchId, isNull);
      expect(cleared.toQueryParameters(), {'eventId': 'EVT_01'});
    });

    test('RBAC: canViewBranchContributionsReport enforces clan/branch management roles', () {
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
        fullName: 'Trưởng Chi 2',
        branchName: 'Chi 2',
        managedBranchId: 'BR_CHI_2',
        globalRoles: {SystemRole.roleBranchHead},
      );
      const member = DualRbacSession(
        accountId: 'A4',
        memberId: 'M4',
        fullName: 'Con cháu',
        branchName: 'Chi 2',
        globalRoles: {SystemRole.roleMember},
      );

      expect(clanHead.canViewBranchContributionsReport, isTrue);
      expect(clanHead.isBranchScopedForReports, isFalse);

      expect(admin.canViewBranchContributionsReport, isTrue);
      expect(admin.isBranchScopedForReports, isFalse);

      expect(branchHead.canViewBranchContributionsReport, isTrue);
      expect(branchHead.isBranchScopedForReports, isTrue);

      expect(member.canViewBranchContributionsReport, isFalse);
    });

    test('BranchContributionsPdfFallback builds PDF and CSV bytes', () async {
      final report = BranchContributionsReportModel(
        generatedAt: DateTime(2026, 4, 20, 10, 0),
        filters: const BranchContributionsFiltersModel(year: 2026),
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
            parentBranchId: null,
            generationLevel: 2,
            depth: 0,
            leaf: false,
            childBranchCount: 1,
            directMemberCount: 12,
            directContributingMemberCount: 6,
            directContributionCount: 6,
            directCashAmount: 20000000,
            directInKindAmount: 0,
            directTotalAmount: 20000000,
            descendantsCashAmount: 10000000,
            descendantsInKindAmount: 5000000,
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
            directMemberCount: 8,
            directContributingMemberCount: 4,
            directContributionCount: 4,
            directCashAmount: 10000000,
            directInKindAmount: 5000000,
            directTotalAmount: 15000000,
            descendantsCashAmount: 0,
            descendantsInKindAmount: 0,
            descendantsTotalAmount: 0,
            recursiveCashAmount: 10000000,
            recursiveInKindAmount: 5000000,
            recursiveTotalAmount: 15000000,
            sharePercent: 42.86,
            rank: 2,
          ),
        ],
      );

      final pdf = await BranchContributionsPdfFallback.buildPdf(report);
      expect(pdf.length, greaterThan(200));
      expect(String.fromCharCodes(pdf.take(5)), '%PDF-');

      final csv = BranchContributionsPdfFallback.buildCsv(report);
      final csvText = utf8.decode(csv);
      expect(csvText, contains('Chi 1 - Ngành Trưởng'));
      expect(csvText, contains('Nhánh 1A - Phái Đông'));
      expect(csvText, contains('35000000'));
      expect(csvText, contains('42.86'));
    });
  });
}
