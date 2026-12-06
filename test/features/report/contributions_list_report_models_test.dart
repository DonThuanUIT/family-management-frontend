import 'package:familyfund_app/core/security/rbac_models.dart';
import 'package:familyfund_app/features/report/data/models/contributions_list_report_models.dart';
import 'package:familyfund_app/features/report/presentation/utils/contributions_report_pdf_fallback.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ContributionsListReportModel & RBAC Tests (US-68)', () {
    test('fromJson parses filters, summary totals, cash/in-kind rows, and page metadata', () {
      final json = <String, dynamic>{
        'generatedAt': '2026-04-20T10:30:00Z',
        'filters': {
          'eventId': 'EVT_2026_01',
          'from': '2026-04-01',
          'to': '2026-04-30',
          'type': 'InKind',
          'branchId': 'BR_CHI_1',
        },
        'summary': {
          'contributionCount': 12,
          'cashCount': 8,
          'inKindCount': 4,
          'cashTotal': 25000000,
          'inKindTotal': 14500000,
          'grandTotal': 39500000,
        },
        'page': {'page': 1, 'size': 20, 'totalElements': 45, 'totalPages': 3},
        'rows': [
          {
            'contributionId': 'CTB_01',
            'contributionDate': '2026-04-15T09:00:00Z',
            'eventId': 'EVT_2026_01',
            'eventName': 'Đại Lễ Giỗ Tổ',
            'memberId': 'MEM_01',
            'memberFullName': 'Ông Nguyễn Trọng Hoàng',
            'branchId': 'BR_CHI_1',
            'branchName': 'Chi 1',
            'contributionType': 'Cash',
            'cashAmount': 10000000,
            'paymentMethod': 'BankTransfer',
            'receiptNumber': 'PT-001',
            'totalMonetaryValue': 10000000,
          },
          {
            'contributionId': 'CTB_02',
            'contributionDate': '2026-04-16T08:00:00Z',
            'eventId': 'EVT_2026_01',
            'eventName': 'Đại Lễ Giỗ Tổ',
            'memberId': 'MEM_02',
            'memberFullName': 'Bà Trần Thị Ngọc',
            'branchId': 'BR_CHI_1',
            'branchName': 'Chi 1',
            'contributionType': 'InKind',
            'receiptNumber': 'HV-002',
            'itemName': 'Bộ Lư Đồng Ngũ Sự',
            'quantity': 1,
            'unit': 'bộ',
            'estimatedValue': 8500000,
            'convertedMonetaryValue': 8500000,
            'conversionMethod': 'Invoice',
            'inKindStatus': 'AddedToCommonAssets',
            'totalMonetaryValue': 8500000,
          },
        ],
      };

      final report = ContributionsListReportModel.fromJson(json);

      expect(report.filters.eventId, 'EVT_2026_01');
      expect(report.filters.fromQuery, '2026-04-01');
      expect(report.filters.toQuery, '2026-04-30');
      expect(report.filters.type, 'InKind');
      expect(report.filters.typeFilter, ContributionReportTypeFilter.inKind);
      expect(report.filters.hasActiveFilters, isTrue);

      expect(report.summary.contributionCount, 12);
      expect(report.summary.cashTotal, 25000000);
      expect(report.summary.inKindTotal, 14500000);
      expect(report.summary.grandTotal, 39500000);

      expect(report.page.page, 1);
      expect(report.page.displayPage, 2);
      expect(report.page.hasPrevious, isTrue);
      expect(report.page.hasNext, isTrue);

      expect(report.rows.length, 2);
      final cashRow = report.rows[0];
      expect(cashRow.isCash, isTrue);
      expect(cashRow.paymentMethodDisplayName, 'Chuyển khoản ngân hàng');

      final inKindRow = report.rows[1];
      expect(inKindRow.isInKind, isTrue);
      expect(inKindRow.formattedQuantityUnit, '1 bộ');
      expect(inKindRow.conversionMethodDisplayName, 'Theo hóa đơn');
      expect(inKindRow.inKindStatusDisplayName, 'Nhập tài sản chung');
    });

    test('inKindStatus and conversionMethod map all backend enum values', () {
      ContributionReportRowModel rowWith(String status, String method) =>
          ContributionReportRowModel.fromJson({
            'contributionId': 'C1',
            'contributionType': 'InKind',
            'inKindStatus': status,
            'conversionMethod': method,
            'totalMonetaryValue': 1000,
          });

      expect(
        rowWith('Pending', 'BtcBenchmark').inKindStatusDisplayName,
        'Chờ xử lý',
      );
      expect(
        rowWith('Consumed', 'Invoice').inKindStatusDisplayName,
        'Đã dùng cho lễ',
      );
      expect(
        rowWith('Returned', 'Agreement').inKindStatusDisplayName,
        'Đã trả lại',
      );
      expect(
        rowWith('AddedToCommonAssets', 'BtcBenchmark').inKindStatusDisplayName,
        'Nhập tài sản chung',
      );
      expect(
        rowWith('Pending', 'BtcBenchmark').conversionMethodDisplayName,
        'Định giá BTC',
      );
      expect(
        rowWith('Pending', 'Agreement').conversionMethodDisplayName,
        'Theo thỏa thuận',
      );
    });

    test('DualRbacSession permissions match US-68 matrix', () {
      const clanHead = DualRbacSession(
        accountId: 'A1',
        memberId: 'M1',
        fullName: 'Trưởng tộc',
        branchName: 'Chi gốc',
        globalRoles: {SystemRole.roleClanHead},
      );
      const admin = DualRbacSession(
        accountId: 'A2',
        memberId: 'M2',
        fullName: 'Admin',
        branchName: 'Chi gốc',
        globalRoles: {SystemRole.roleAdmin},
      );
      const branchHead = DualRbacSession(
        accountId: 'A3',
        memberId: 'M3',
        fullName: 'Trưởng chi 2',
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

      expect(clanHead.canViewContributionsListReport, isTrue);
      expect(clanHead.isBranchScopedForReports, isFalse);

      expect(admin.canViewContributionsListReport, isTrue);
      expect(admin.isBranchScopedForReports, isFalse);

      expect(branchHead.canViewContributionsListReport, isTrue);
      expect(branchHead.isBranchScopedForReports, isTrue);

      expect(member.canViewContributionsListReport, isFalse);
    });

    test('ContributionsReportPdfFallback builds PDF and CSV bytes', () async {
      final report = ContributionsListReportModel(
        generatedAt: DateTime(2026, 4, 20, 10, 0),
        filters: const ContributionsReportFiltersModel(),
        summary: const ContributionsReportSummaryModel(
          contributionCount: 1,
          cashCount: 1,
          inKindCount: 0,
          cashTotal: 5000000,
          inKindTotal: 0,
          grandTotal: 5000000,
        ),
        rows: [
          ContributionReportRowModel(
            contributionId: 'CTB_TEST',
            contributionDate: DateTime(2026, 4, 18, 9, 0),
            eventId: 'EVT_01',
            eventName: 'Lễ Giỗ Tổ',
            memberId: 'MEM_01',
            memberFullName: 'Ông Lê Văn A',
            branchId: 'BR_01',
            branchName: 'Chi 1',
            contributionType: 'Cash',
            cashAmount: 5000000,
            paymentMethod: 'Cash',
            receiptNumber: 'PT-999',
            totalMonetaryValue: 5000000,
          ),
        ],
        page: const ContributionsReportPageMetaModel(
          page: 0,
          size: 20,
          totalElements: 1,
          totalPages: 1,
        ),
      );

      final pdf = await ContributionsReportPdfFallback.buildPdf(report);
      expect(pdf.length, greaterThan(200));
      expect(String.fromCharCodes(pdf.take(5)), '%PDF-');

      final csv = ContributionsReportPdfFallback.buildCsv(report);
      final csvText = String.fromCharCodes(csv);
      expect(csvText, contains('PT-999'));
      expect(csvText, contains('5000000'));
    });
  });
}
