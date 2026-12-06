import 'package:familyfund_app/features/report/data/models/event_transparency_report_models.dart';
import 'package:familyfund_app/features/report/presentation/utils/transparency_report_pdf_fallback.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('EventTransparencyReportModel & ActualExpenseItemModel Tests', () {
    test('fromJson parses SURPLUS closed event report accurately', () {
      final json = <String, dynamic>{
        'eventId': 'EVT_2026_01',
        'eventName': 'Đại Lễ Giỗ Tổ Xuân 2026',
        'clanId': 'CLAN_01',
        'eventStatus': 'Closed',
        'eventDatetime': '2026-04-18T08:30:00Z',
        'location': 'Từ Đường Đại Tộc',
        'estimatedBudget': 40000000,
        'closedAt': '2026-04-20T17:00:00Z',
        'readOnly': true,
        'isEventClosed': true,
        'totalCashContribution': 45000000,
        'cashDirectAmount': 27000000,
        'bankTransferAmount': 18000000,
        'cashContributionCount': 48,
        'totalInKindConvertedValue': 12000000,
        'inKindContributionCount': 6,
        'totalRevenueValue': 57000000,
        'totalActualExpense': 38500000,
        'actualExpenseCount': 2,
        'pendingExpenseAmount': 0,
        'pendingExpenseCount': 0,
        'surplusOrDeficit': 6500000,
        'balanceStatus': 'SURPLUS',
        'totalSurplusOrDeficit': 18500000,
        'totalBalanceStatus': 'SURPLUS',
        'isSurplus': true,
        'isDeficit': false,
        'generatedAt': '2026-04-21T09:00:00Z',
        'actualExpenses': [
          {
            'settlementVoucherId': 'SET_01',
            'advanceVoucherId': 'ADV_01',
            'taskId': 'TSK_01',
            'taskName': 'Mâm cỗ tế tổ',
            'recipientMemberId': 'MEM_01',
            'recipientMemberName': 'Ông Nguyễn Văn Thịnh',
            'advanceAmount': 24000000,
            'actualExpenseAmount': 22000000,
            'differenceAmount': -2000000,
            'status': 'Settled',
            'expenseNotes': 'Đặt cỗ trọn gói',
            'invoiceAttachmentUrl': 'CHUNG_TU_CHI/CLAN_01/SET_01/bill1.jpg,CHUNG_TU_CHI/CLAN_01/SET_01/bill2.pdf',
            'settledAt': '2026-04-19T10:15:00Z',
          },
          {
            'settlementVoucherId': 'SET_02',
            'advanceVoucherId': 'ADV_02',
            'taskId': 'TSK_02',
            'taskName': 'Thuê rạp & âm thanh',
            'recipientMemberId': 'MEM_02',
            'recipientMemberName': 'Anh Lê Hữu Tuấn',
            'advanceAmount': 15000000,
            'actualExpenseAmount': 16500000,
            'differenceAmount': 1500000,
            'status': 'Valid',
            'expenseNotes': 'Bổ sung mái che sân',
            'invoiceAttachmentUrl': null,
            'settledAt': '2026-04-19T14:30:00Z',
          },
        ],
      };

      final report = EventTransparencyReportModel.fromJson(json);

      expect(report.eventId, 'EVT_2026_01');
      expect(report.readOnly, isTrue);
      expect(report.isEventClosed, isTrue);
      expect(report.eventStatusDisplayName, 'Đã khóa sổ minh bạch');
      expect(report.balanceStatus, TransparencyBalanceStatus.surplus);
      expect(report.totalBalanceStatus, TransparencyBalanceStatus.surplus);
      expect(report.isSurplus, isTrue);
      expect(report.isDeficit, isFalse);
      expect(report.cashDirectRatio, closeTo(0.6, 0.0001));
      expect(report.bankTransferRatio, closeTo(0.4, 0.0001));
      expect(report.hasInKindRevenue, isTrue);
      expect(report.hasPendingExpenses, isFalse);
      expect(report.totalAdvanceAmount, 39000000.0);
      expect(report.totalDifferenceAmount, -500000.0);
      expect(report.actualExpenses.length, 2);

      final item1 = report.actualExpenses[0];
      expect(item1.statusDisplayName, 'Đã tất toán');
      expect(item1.isRefund, isTrue);
      expect(item1.isAdditionalPayment, isFalse);
      expect(item1.differenceLabel, 'Hoàn thừa quỹ');
      expect(item1.invoiceAttachmentUrls.length, 2);
      expect(item1.hasInvoiceAttachment, isTrue);

      final item2 = report.actualExpenses[1];
      expect(item2.statusDisplayName, 'Hợp lệ');
      expect(item2.isAdditionalPayment, isTrue);
      expect(item2.isRefund, isFalse);
      expect(item2.differenceLabel, 'Chi bổ sung');
      expect(item2.hasInvoiceAttachment, isFalse);
    });

    test('fromJson handles DEFICIT open event with pending expenses', () {
      final report = EventTransparencyReportModel.fromJson(const {
        'eventId': 'EVT_DEF',
        'eventName': 'Lễ Khánh Thành',
        'eventStatus': 'Ended',
        'readOnly': true,
        'isEventClosed': false,
        'totalCashContribution': 10000000,
        'cashDirectAmount': 10000000,
        'bankTransferAmount': 0,
        'cashContributionCount': 5,
        'totalInKindConvertedValue': 0,
        'inKindContributionCount': 0,
        'totalRevenueValue': 10000000,
        'totalActualExpense': 14000000,
        'actualExpenseCount': 1,
        'pendingExpenseAmount': 2500000,
        'pendingExpenseCount': 2,
        'surplusOrDeficit': -4000000,
        'balanceStatus': 'DEFICIT',
        'totalSurplusOrDeficit': -4000000,
        'totalBalanceStatus': 'DEFICIT',
        'isSurplus': false,
        'isDeficit': true,
        'actualExpenses': [],
      });

      expect(report.isEventClosed, isFalse);
      expect(report.balanceStatus, TransparencyBalanceStatus.deficit);
      expect(report.hasInKindRevenue, isFalse);
      expect(report.hasPendingExpenses, isTrue);
      expect(report.pendingExpenseCount, 2);
      expect(report.pendingExpenseAmount, 2500000.0);
    });

    test('fromJson handles empty BALANCED event safely', () {
      final report = EventTransparencyReportModel.fromJson(const {
        'eventId': 'EVT_EMPTY',
        'eventName': 'Sự kiện mới',
        'eventStatus': 'Draft',
        'balanceStatus': 'BALANCED',
        'totalBalanceStatus': 'BALANCED',
      });

      expect(report.balanceStatus, TransparencyBalanceStatus.balanced);
      expect(report.cashDirectRatio, 0.0);
      expect(report.bankTransferRatio, 0.0);
      expect(report.actualExpenses, isEmpty);
      expect(report.formatSignedCurrency(0), '0 ₫');
    });

    test('TransparencyReportPdfFallback generates PDF and CSV bytes', () async {
      final report = EventTransparencyReportModel(
        eventId: 'EVT_EXPORT',
        eventName: 'Đại Lễ Giỗ Tổ Test',
        clanId: 'CLAN_01',
        eventStatus: 'Closed',
        estimatedBudget: 30000000,
        isEventClosed: true,
        totalCashContribution: 35000000,
        cashDirectAmount: 20000000,
        bankTransferAmount: 15000000,
        cashContributionCount: 20,
        totalInKindConvertedValue: 5000000,
        inKindContributionCount: 2,
        totalRevenueValue: 40000000,
        totalActualExpense: 25000000,
        actualExpenseCount: 1,
        pendingExpenseAmount: 0,
        pendingExpenseCount: 0,
        surplusOrDeficit: 10000000,
        balanceStatus: TransparencyBalanceStatus.surplus,
        totalSurplusOrDeficit: 15000000,
        totalBalanceStatus: TransparencyBalanceStatus.surplus,
        isSurplus: true,
        isDeficit: false,
        actualExpenses: [
          ActualExpenseItemModel(
            settlementVoucherId: 'SET_99',
            advanceVoucherId: 'ADV_99',
            taskId: 'TSK_99',
            taskName: 'Cỗ bàn',
            recipientMemberId: 'MEM_99',
            recipientMemberName: 'Ông A',
            advanceAmount: 25000000,
            actualExpenseAmount: 25000000,
            differenceAmount: 0,
            status: 'Settled',
            settledAt: DateTime(2026, 4, 19),
          ),
        ],
        generatedAt: DateTime(2026, 4, 20, 10, 0),
      );

      final pdfBytes = await TransparencyReportPdfFallback.buildPdf(report);
      expect(pdfBytes.length, greaterThan(200));
      // PDF magic header %PDF-
      expect(String.fromCharCodes(pdfBytes.take(5)), '%PDF-');

      final csvBytes = TransparencyReportPdfFallback.buildCsv(report);
      final csvText = String.fromCharCodes(csvBytes);
      expect(csvText, contains('EVT_EXPORT'));
      expect(csvText, contains('35000000'));
      expect(csvText, contains('SET_99'));
    });
  });
}
