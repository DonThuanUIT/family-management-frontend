import 'package:flutter_test/flutter_test.dart';
import 'package:familyfund_app/features/event/data/models/event_lock_precheck_models.dart';

void main() {
  group('EventLockPrecheckModel Tests', () {
    test('canClose true when all blocking counts are 0', () {
      const model = EventLockPrecheckModel(
        eventId: 'EVT_01',
        eventName: 'Đại Lễ Giỗ Tổ',
        status: 'Ongoing',
        canClose: true,
        summaryMessage: 'Đủ điều kiện khóa sổ',
        needsExplanationCount: 0,
        needsExplanationVouchers: [],
        unsettledAdvanceCount: 0,
        unsettledAdvanceVouchers: [],
        uncompletedTaskCount: 0,
        uncompletedTasks: [],
      );

      expect(model.canClose, isTrue);
      expect(model.totalBlockingCount, equals(0));
    });

    test('canClose false when there are blocking issues', () {
      final model = EventLockPrecheckModel(
        eventId: 'EVT_01',
        eventName: 'Đại Lễ Giỗ Tổ',
        status: 'Ongoing',
        canClose: false,
        summaryMessage: 'Còn 3 điểm nghẽn chặn khóa sổ',
        needsExplanationCount: 1,
        needsExplanationVouchers: [
          const PendingSettlementItemModel(
            settlementVoucherId: 'SET_01',
            advanceVoucherId: 'ADV_01',
            taskId: 'TSK_01',
            taskName: 'Mua vàng mã',
            recipientMemberId: 'MEM_01',
            recipientMemberName: 'Nguyễn Văn A',
            actualExpenseAmount: 5000000,
            differenceAmount: 1000000,
            status: 'NeedsExplanation',
            rejectionReason: 'Vượt trần định mức',
          ),
        ],
        unsettledAdvanceCount: 1,
        unsettledAdvanceVouchers: [
          UnsettledAdvanceItemModel(
            advanceVoucherId: 'ADV_02',
            taskId: 'TSK_02',
            taskName: 'Thuê bàn ghế',
            recipientMemberId: 'MEM_02',
            recipientMemberName: 'Trần Thị B',
            advanceAmount: 3000000,
            status: 'ChuaTatToan',
            settlementDeadline: DateTime(2026, 5, 1),
          ),
        ],
        uncompletedTaskCount: 1,
        uncompletedTasks: [
          UncompletedTaskItemModel(
            taskId: 'TSK_03',
            taskName: 'Dọn dẹp từ đường',
            status: 'Ongoing',
            assignedMemberId: 'MEM_03',
            assignedMemberName: 'Lê Văn C',
            deadline: DateTime(2026, 5, 2),
          ),
        ],
      );

      expect(model.canClose, isFalse);
      expect(model.totalBlockingCount, equals(3));
      expect(model.needsExplanationCount, equals(1));
      expect(model.unsettledAdvanceCount, equals(1));
      expect(model.uncompletedTaskCount, equals(1));

      expect(
        model.needsExplanationVouchers[0].formattedActualExpense,
        contains('5.000.000'),
      );
      expect(
        model.unsettledAdvanceVouchers[0].formattedAdvanceAmount,
        contains('3.000.000'),
      );
      expect(model.uncompletedTasks[0].taskName, equals('Dọn dẹp từ đường'));
    });

    test('fromJson and toJson roundtrip', () {
      final json = {
        'eventId': 'EVT_2026_TEST',
        'eventName': 'Lễ Mừng Thọ',
        'status': 'Ongoing',
        'canClose': false,
        'summaryMessage': 'Tồn đọng 1 khoản cần giải trình',
        'needsExplanationCount': 1,
        'needsExplanationVouchers': [
          {
            'settlementVoucherId': 'SET_99',
            'advanceVoucherId': 'ADV_99',
            'taskId': 'TSK_99',
            'taskName': 'Làm thiệp mừng thọ',
            'recipientMemberId': 'MEM_99',
            'recipientMemberName': 'Hoàng Văn D',
            'actualExpenseAmount': 1200000.0,
            'differenceAmount': 200000.0,
            'status': 'NeedsExplanation',
            'rejectionReason': 'Hóa đơn rách',
          },
        ],
        'unsettledAdvanceCount': 0,
        'unsettledAdvanceVouchers': [],
        'uncompletedTaskCount': 0,
        'uncompletedTasks': [],
      };

      final model = EventLockPrecheckModel.fromJson(json);
      expect(model.eventId, equals('EVT_2026_TEST'));
      expect(model.canClose, isFalse);
      expect(model.needsExplanationCount, equals(1));
      expect(
        model.needsExplanationVouchers[0].rejectionReason,
        equals('Hóa đơn rách'),
      );

      final out = model.toJson();
      expect(out['eventId'], equals('EVT_2026_TEST'));
      expect(out['canClose'], isFalse);
    });
  });
}
