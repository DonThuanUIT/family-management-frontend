import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/advance_voucher_remote_datasource.dart';
import '../../data/datasources/settlement_remote_datasource.dart';
import '../../data/models/advance_voucher_models.dart';
import '../../data/models/settlement_models.dart';
import '../../../event/presentation/providers/event_providers.dart';

final settlementReceiptProvider = FutureProvider.autoDispose
    .family<Uint8List, ({String settlementId, String fileName})>((
      ref,
      receipt,
    ) {
      return ref
          .watch(settlementRemoteDataSourceProvider)
          .downloadReceipt(receipt.settlementId, receipt.fileName);
    });

/// Cặp dữ liệu đối soát: Phiếu tạm ứng và Phiếu quyết toán tương ứng
class AdvanceSettlementAuditItem {
  final AdvanceVoucherModel advance;
  final SettlementModel? settlement;

  const AdvanceSettlementAuditItem({required this.advance, this.settlement});

  /// Số tiền thực chi thực tế: lấy từ settlement nếu có, nếu chưa nộp thì bằng 0 hoặc bằng tạm ứng
  double get actualExpenseAmount => settlement?.actualExpenseAmount ?? 0.0;

  /// Số tiền chênh lệch (thực chi - tạm ứng)
  double get differenceAmount =>
      settlement?.differenceAmount ??
      (actualExpenseAmount > 0
          ? actualExpenseAmount - advance.advanceAmount.toDouble()
          : 0.0);

  bool get isDeficit => differenceAmount > 0;
  bool get isRefund => differenceAmount < 0;
  bool get isExactMatch => differenceAmount == 0;

  bool get isPendingReview => switch (settlement?.settlementStatus) {
    ExpenseSettlementStatusEnum.awaitingVerification ||
    ExpenseSettlementStatusEnum.pendingReview => true,
    null => advance.status == AdvanceVoucherStatusEnum.pendingReview,
    _ => false,
  };

  bool get isNeedsExplanation =>
      settlement?.settlementStatus ==
      ExpenseSettlementStatusEnum.needsExplanation;

  bool get isAwaitingBalance =>
      settlement?.settlementStatus == ExpenseSettlementStatusEnum.valid &&
      !isExactMatch;

  bool get isSettled =>
      settlement?.settlementStatus == ExpenseSettlementStatusEnum.settled ||
      (advance.status == AdvanceVoucherStatusEnum.settled &&
          !isAwaitingBalance);
}

/// Provider tra cứu chi tiết quyết toán theo mã phiếu tạm ứng
final settlementByAdvanceProvider =
    FutureProvider.family<SettlementModel?, String>((ref, advanceVoucherId) {
      return ref
          .watch(settlementRemoteDataSourceProvider)
          .getSettlementByAdvance(advanceVoucherId);
    }, retry: (_, _) => null);

/// Provider tổng hợp danh sách phiếu tạm ứng và hồ sơ quyết toán trong sự kiện
final eventSettlementsProvider =
    FutureProvider.family<List<AdvanceSettlementAuditItem>, String>((
      ref,
      eventId,
    ) async {
      final advanceDs = ref.watch(advanceVoucherRemoteDataSourceProvider);
      final settlementDs = ref.watch(settlementRemoteDataSourceProvider);

      // 1. Lấy tất cả phiếu tạm ứng của sự kiện từ database
      final advances = await advanceDs.getAdvanceVouchers(eventId: eventId);

      // 2. Với mỗi phiếu tạm ứng, thử lấy thông tin quyết toán tương ứng song song
      final results = await Future.wait(
        advances.map((adv) async {
          final settlement = await settlementDs.getSettlementByAdvance(
            adv.advanceVoucherId,
          );
          return AdvanceSettlementAuditItem(
            advance: adv,
            settlement: settlement,
          );
        }),
      );

      return results;
    }, retry: (_, _) => null);

/// Controller xử lý các nghiệp vụ nộp quyết toán, đối soát, từ chối và xác nhận chênh lệch
class SettlementActionController {
  final Ref _ref;

  SettlementActionController(this._ref);

  SettlementRemoteDataSource get _datasource =>
      _ref.read(settlementRemoteDataSourceProvider);

  /// Nộp ảnh chứng từ hóa đơn thực chi (US-54)
  Future<SettlementModel> submitReceipts(
    SubmitReceiptsRequestDto request, {
    List<Uint8List>? files,
    List<String>? fileNames,
  }) async {
    final result = await _datasource.submitReceipts(
      request,
      files: files,
      fileNames: fileNames,
    );
    _invalidateRelatedProviders(request.advanceVoucherId);
    return result;
  }

  /// Thủ quỹ đối soát và duyệt quyết toán (US-12)
  Future<SettlementModel> reconcileSettlement(
    ReconcileSettlementRequestDto request,
  ) async {
    final result = await _datasource.reconcileSettlement(request);
    _invalidateRelatedProviders(request.advanceVoucherId);
    return result;
  }

  /// Thủ quỹ từ chối chứng từ: chuyển sang NeedsExplanation, bật cờ chặn khóa sổ (US-55)
  Future<SettlementModel> rejectSettlement(
    RejectSettlementRequestDto request,
  ) async {
    final result = await _datasource.rejectSettlement(request);
    _invalidateRelatedProviders(request.advanceVoucherId);
    return result;
  }

  /// Thủ quỹ xác nhận thu hồi tiền thừa (hoàn ứng) hoặc chi bù tiền thiếu (US-56)
  Future<SettlementModel> confirmSettlementBalance(
    ConfirmSettlementBalanceRequestDto request,
  ) async {
    final result = await _datasource.confirmSettlementBalance(request);
    _invalidateRelatedProviders(request.advanceVoucherId);
    return result;
  }

  void _invalidateRelatedProviders(String advanceVoucherId) {
    _ref.invalidate(settlementByAdvanceProvider(advanceVoucherId));
    _ref.invalidate(eventSettlementsProvider);
    _ref.invalidate(eventBudgetSummaryProvider);
  }
}

final settlementActionControllerProvider = Provider<SettlementActionController>(
  (ref) {
    return SettlementActionController(ref);
  },
);
