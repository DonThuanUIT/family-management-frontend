import 'package:familyfund_app/core/security/rbac_models.dart';
import 'package:familyfund_app/features/report/data/models/event_transparency_report_models.dart';
import 'package:familyfund_app/features/report/data/models/financial_vouchers_report_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('FinancialVouchersReportModel & RBAC Tests (US-70)', () {
    test('fromJson parses event header, balance summary, byType totals, 3 voucher types, and page meta', () {
      final json = <String, dynamic>{
        'generatedAt': '2026-04-20T10:30:00Z',
        'event': {
          'eventId': 'EVT_70',
          'eventName': 'Đại Lễ Giỗ Tổ 2026',
          'clanId': 'CLAN_01',
          'status': 'Ongoing',
          'eventDatetime': '2026-04-18T08:00:00Z',
          'location': 'Từ Đường Đại Tộc',
        },
        'filters': {'voucherType': 'Settlement'},
        'summary': {
          'totalIncome': 4500000,
          'cashIncome': 3000000,
          'inKindIncome': 1500000,
          'totalExpense': 1800000,
          'pendingExpense': 600000,
          'balance': 2700000,
          'balanceStatus': 'SURPLUS',
          'balanced': false,
          'voucherCount': 8,
          'advanceCount': 3,
          'contributionCount': 3,
          'settlementCount': 2,
          'byType': [
            {
              'voucherType': 'Advance',
              'count': 3,
              'totalAmount': 3500000,
              'settledCount': 1,
            },
            {
              'voucherType': 'Contribution',
              'count': 3,
              'totalAmount': 5000000,
              'settledCount': 3,
            },
            {
              'voucherType': 'Settlement',
              'count': 2,
              'totalAmount': 2400000,
              'settledCount': 1,
            },
          ],
        },
        'vouchers': [
          {
            'voucherType': 'Advance',
            'voucherId': 'ADV_70_3',
            'voucherCode': 'TU-2026-003',
            'issuedAt': '2026-03-03T02:00:00Z',
            'relatedPersonId': 'MEM_01',
            'relatedPersonName': 'Lê Văn Nhận',
            'amount': 500000,
            'status': 'Overdue',
            'settled': false,
            'referenceLabel': 'Thuê loa đài',
            'settlementDeadline': '2026-03-10T02:00:00Z',
          },
          {
            'voucherType': 'Contribution',
            'voucherId': 'CTB_70_2',
            'voucherCode': 'HV-2026-002',
            'issuedAt': '2026-03-02T02:00:00Z',
            'relatedPersonName': 'Trần Thị Ngọc',
            'amount': 500000,
            'status': 'Returned',
            'settled': true,
            'referenceLabel': 'Đại Lễ Giỗ Tổ 2026',
            'notes': 'Hoàn trả lễ vật',
          },
          {
            'voucherType': 'Settlement',
            'voucherId': 'SET_70_1',
            'voucherCode': 'PC-2026-001',
            'issuedAt': '2026-03-04T02:00:00Z',
            'relatedPersonName': 'Nguyễn Văn Chi',
            'amount': 1800000,
            'status': 'Valid',
            'settled': true,
            'referenceLabel': 'Mâm cỗ tế lễ',
            'invoiceUrl': 'CHUNG_TU_CHI/EVT_70/SET_70_1/hd.pdf',
          },
        ],
        'page': {'page': 0, 'size': 50, 'totalElements': 8, 'totalPages': 1},
      };

      final report = FinancialVouchersReportModel.fromJson(json);

      expect(report.event.eventId, 'EVT_70');
      expect(report.event.eventName, 'Đại Lễ Giỗ Tổ 2026');
      expect(report.voucherTypeFilter, 'Settlement');

      expect(report.summary.totalIncome, 4500000);
      expect(report.summary.totalExpense, 1800000);
      expect(report.summary.pendingExpense, 600000);
      expect(report.summary.balance, 2700000);
      expect(report.summary.statusEnum, TransparencyBalanceStatus.surplus);
      expect(report.summary.settledVoucherCount, 5);

      expect(report.vouchers.length, 3);
      expect(report.vouchers[0].isOverdue, isTrue);
      expect(report.vouchers[0].statusLabel, 'Quá hạn quyết toán');
      expect(report.vouchers[1].isReturnedInKind, isTrue);
      expect(report.vouchers[1].statusLabel, 'Đã trả lại (không tính thu)');
      expect(report.vouchers[2].hasInvoice, isTrue);
      expect(report.vouchers[2].invoiceAttachments, [
        'CHUNG_TU_CHI/EVT_70/SET_70_1/hd.pdf',
      ]);
      expect(report.page.totalElements, 8);
    });

    test('FinancialVouchersQuery formats query params cleanly', () {
      const fullQuery = FinancialVouchersQuery(
        eventId: 'EVT_70',
        voucherType: 'Settlement',
        page: 1,
        size: 20,
      );
      expect(fullQuery.toQueryParameters(), {
        'eventId': 'EVT_70',
        'voucherType': 'Settlement',
        'page': 1,
        'size': 20,
      });
      expect(fullQuery.toQueryParameters(format: 'pdf', includePaging: false), {
        'eventId': 'EVT_70',
        'voucherType': 'Settlement',
        'format': 'pdf',
      });

      final cleared = fullQuery.copyWith(clearVoucherType: true, page: 0);
      expect(cleared.voucherType, isNull);
      expect(cleared.toQueryParameters(), {
        'eventId': 'EVT_70',
        'page': 0,
        'size': 20,
      });
    });

    test('RBAC: canViewFinancialVouchersReport enforces management roles', () {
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

      expect(clanHead.canViewFinancialVouchersReport, isTrue);
      expect(admin.canViewFinancialVouchersReport, isTrue);
      expect(branchHead.canViewFinancialVouchersReport, isTrue);
      expect(member.canViewFinancialVouchersReport, isFalse);
    });
  });
}
