import 'package:flutter_test/flutter_test.dart';
import 'package:familyfund_app/features/finance/data/models/advance_voucher_models.dart';
import 'package:familyfund_app/features/finance/data/models/settlement_models.dart';

void main() {
  group('ExpenseSettlementStatusEnum Tests', () {
    test('fromCode maps correct statuses', () {
      expect(
        ExpenseSettlementStatusEnum.fromCode('ChoDoiSoat'),
        equals(ExpenseSettlementStatusEnum.awaitingVerification),
      );
      expect(
        ExpenseSettlementStatusEnum.fromCode('PendingReview'),
        equals(ExpenseSettlementStatusEnum.pendingReview),
      );
      expect(
        ExpenseSettlementStatusEnum.fromCode('Valid'),
        equals(ExpenseSettlementStatusEnum.valid),
      );
      expect(
        ExpenseSettlementStatusEnum.fromCode('NeedsExplanation'),
        equals(ExpenseSettlementStatusEnum.needsExplanation),
      );
      expect(
        ExpenseSettlementStatusEnum.fromCode('Settled'),
        equals(ExpenseSettlementStatusEnum.settled),
      );
    });

    test('default fallback is ChoDoiSoat for null or unknown code', () {
      expect(
        ExpenseSettlementStatusEnum.fromCode(null),
        equals(ExpenseSettlementStatusEnum.awaitingVerification),
      );
      expect(
        ExpenseSettlementStatusEnum.fromCode('unknown_code'),
        equals(ExpenseSettlementStatusEnum.awaitingVerification),
      );
    });
  });

  group('SettlementModel Variance & Difference Tests', () {
    test('Chi bù (Deficit): Thực chi vượt tạm ứng -> difference > 0', () {
      final model = SettlementModel(
        settlementVoucherId: 'SET-01',
        advanceVoucherId: 'ADV-01',
        advanceAmount: 10000000,
        actualExpenseAmount: 12500000,
        differenceAmount: 2500000,
        advanceVoucherStatus: AdvanceVoucherStatusEnum.pendingReview,
        settlementStatus: ExpenseSettlementStatusEnum.awaitingVerification,
      );

      expect(model.isDeficit, isTrue);
      expect(model.isRefund, isFalse);
      expect(model.isExactMatch, isFalse);
      expect(model.absDifferenceAmount, equals(2500000));
      expect(model.differenceDescription, contains('Quỹ cần chi bù'));
      expect(model.formattedDifferenceAmount, contains('2.500.000'));
    });

    test('Hoàn ứng (Refund): Thực chi ít hơn tạm ứng -> difference < 0', () {
      final model = SettlementModel(
        settlementVoucherId: 'SET-02',
        advanceVoucherId: 'ADV-02',
        advanceAmount: 10000000,
        actualExpenseAmount: 8500000,
        differenceAmount: -1500000,
        advanceVoucherStatus: AdvanceVoucherStatusEnum.pendingReview,
        settlementStatus: ExpenseSettlementStatusEnum.awaitingVerification,
      );

      expect(model.isDeficit, isFalse);
      expect(model.isRefund, isTrue);
      expect(model.isExactMatch, isFalse);
      expect(model.absDifferenceAmount, equals(1500000));
      expect(model.differenceDescription, contains('Thành viên hoàn ứng'));
      expect(model.formattedDifferenceAmount, contains('1.500.000'));
    });

    test(
      'Khớp đúng (Exact Match): Thực chi bằng tạm ứng -> difference == 0',
      () {
        final model = SettlementModel(
          settlementVoucherId: 'SET-03',
          advanceVoucherId: 'ADV-03',
          advanceAmount: 5000000,
          actualExpenseAmount: 5000000,
          differenceAmount: 0,
          advanceVoucherStatus: AdvanceVoucherStatusEnum.settled,
          settlementStatus: ExpenseSettlementStatusEnum.settled,
        );

        expect(model.isDeficit, isFalse);
        expect(model.isRefund, isFalse);
        expect(model.isExactMatch, isTrue);
        expect(model.differenceDescription, contains('Khớp hoàn toàn'));
      },
    );

    test('invoiceAttachmentUrls parses multiple URLs split by semicolon', () {
      final model = SettlementModel(
        settlementVoucherId: 'SET-04',
        advanceVoucherId: 'ADV-04',
        advanceAmount: 1000000,
        actualExpenseAmount: 1000000,
        differenceAmount: 0,
        invoiceAttachmentUrl: 'https://example.com/inv1.jpg; https://example.com/inv2.png,https://example.com/inv3.pdf',
        advanceVoucherStatus: AdvanceVoucherStatusEnum.pendingReview,
        settlementStatus: ExpenseSettlementStatusEnum.awaitingVerification,
      );

      expect(model.invoiceAttachmentUrls.length, equals(3));
      expect(
        model.invoiceAttachmentUrls[0],
        equals('https://example.com/inv1.jpg'),
      );
      expect(
        model.invoiceAttachmentUrls[1],
        equals('https://example.com/inv2.png'),
      );
      expect(
        model.invoiceAttachmentUrls[2],
        equals('https://example.com/inv3.pdf'),
      );
    });

    test('fromJson and toJson roundtrip', () {
      final json = {
        'settlementVoucherId': 'SET_2026_001',
        'advanceVoucherId': 'ADV_2026_001',
        'taskId': 'TSK_01',
        'taskName': 'Mua đồ cúng',
        'eventId': 'EVT_01',
        'eventName': 'Lễ giỗ',
        'clanId': 'CLAN_01',
        'recipientMemberId': 'MEM_01',
        'recipientName': 'Nguyễn Văn A',
        'advanceAmount': 5000000.0,
        'actualExpenseAmount': 4800000.0,
        'differenceAmount': -200000.0,
        'invoiceAttachmentUrl': 'https://image.com/1.jpg',
        'expenseNotes': 'Mua đủ đồ',
        'advanceVoucherStatus': 'ChoDoiSoat',
        'settlementStatus': 'ChoDoiSoat',
        'rejectionReason': null,
      };

      final model = SettlementModel.fromJson(json);
      expect(model.settlementVoucherId, equals('SET_2026_001'));
      expect(model.advanceAmount, equals(5000000.0));
      expect(model.actualExpenseAmount, equals(4800000.0));
      expect(model.differenceAmount, equals(-200000.0));
      expect(model.isRefund, isTrue);

      final outJson = model.toJson();
      expect(outJson['settlementVoucherId'], equals('SET_2026_001'));
      expect(outJson['actualExpenseAmount'], equals(4800000.0));
    });
  });

  group('Request DTOs serialization', () {
    test('SubmitReceiptsRequestDto toJson', () {
      const dto = SubmitReceiptsRequestDto(
        advanceVoucherId: 'ADV_01',
        actualExpenseAmount: 3500000,
        expenseNotes: 'Chi tiêu đồ ăn',
        invoiceAttachmentUrl: 'https://cdn.com/inv.jpg',
      );
      final json = dto.toJson();
      expect(json['advanceVoucherId'], equals('ADV_01'));
      expect(json['actualExpenseAmount'], equals(3500000));
      expect(json['expenseNotes'], equals('Chi tiêu đồ ăn'));
      expect(json['invoiceAttachmentUrl'], equals('https://cdn.com/inv.jpg'));
    });

    test('ReconcileSettlementRequestDto toJson', () {
      const dto = ReconcileSettlementRequestDto(
        advanceVoucherId: 'ADV_01',
        actualExpenseAmount: 3400000,
        expenseNotes: 'Duyệt đủ',
      );
      final json = dto.toJson();
      expect(json['advanceVoucherId'], equals('ADV_01'));
      expect(json['actualExpenseAmount'], equals(3400000));
      expect(json['expenseNotes'], equals('Duyệt đủ'));
    });

    test('RejectSettlementRequestDto toJson', () {
      const dto = RejectSettlementRequestDto(
        advanceVoucherId: 'ADV_01',
        rejectionReason: 'Thiếu hóa đơn VAT',
      );
      final json = dto.toJson();
      expect(json['advanceVoucherId'], equals('ADV_01'));
      expect(json['rejectionReason'], equals('Thiếu hóa đơn VAT'));
    });

    test('ConfirmSettlementBalanceRequestDto toJson', () {
      const dto = ConfirmSettlementBalanceRequestDto(
        advanceVoucherId: 'ADV_01',
        amount: 200000,
        paymentMethod: 'TIEN_MAT',
        notes: 'Đã nhận tiền mặt',
      );
      final json = dto.toJson();
      expect(json['advanceVoucherId'], equals('ADV_01'));
      expect(json['amount'], equals(200000));
      expect(json['paymentMethod'], equals('TIEN_MAT'));
      expect(json['notes'], equals('Đã nhận tiền mặt'));
    });
  });
}
