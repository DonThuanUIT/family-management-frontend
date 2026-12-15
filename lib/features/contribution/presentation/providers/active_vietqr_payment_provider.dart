import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_state_provider.dart';
import '../../data/models/contribution_models.dart';
import '../../data/repositories/contribution_repository_impl.dart';
import 'contribution_ui_provider.dart';

/// Lưu trữ phiên VietQR đang chờ thanh toán ở cấp ứng dụng (Riverpod)
/// để không bị mất mã QR và không bị ngắt tiến trình lắng nghe khi chuyển tab.
class ActiveVietQrPaymentState {
  final VietQrResponseDto? activeQr;
  final List<MemberAllocationDto> committedAllocations;
  final ElectronicReceiptDto? completedReceipt;
  final bool isPolling;
  final bool isCheckingNow;

  const ActiveVietQrPaymentState({
    this.activeQr,
    this.committedAllocations = const [],
    this.completedReceipt,
    this.isPolling = false,
    this.isCheckingNow = false,
  });

  ActiveVietQrPaymentState copyWith({
    VietQrResponseDto? activeQr,
    bool clearActiveQr = false,
    List<MemberAllocationDto>? committedAllocations,
    ElectronicReceiptDto? completedReceipt,
    bool clearCompletedReceipt = false,
    bool? isPolling,
    bool? isCheckingNow,
  }) {
    return ActiveVietQrPaymentState(
      activeQr: clearActiveQr ? null : (activeQr ?? this.activeQr),
      committedAllocations: committedAllocations ?? this.committedAllocations,
      completedReceipt: clearCompletedReceipt
          ? null
          : (completedReceipt ?? this.completedReceipt),
      isPolling: isPolling ?? this.isPolling,
      isCheckingNow: isCheckingNow ?? this.isCheckingNow,
    );
  }
}

class ActiveVietQrPaymentNotifier extends Notifier<ActiveVietQrPaymentState> {
  Timer? _pollTimer;
  bool _checking = false;

  @override
  ActiveVietQrPaymentState build() {
    ref.watch(
      authStateProvider.select(
        (auth) => (accountId: auth.user?.accountId, clanId: auth.user?.clanId),
      ),
    );
    ref.onDispose(_cancelTimer);
    return const ActiveVietQrPaymentState();
  }

  void _cancelTimer() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  void startSession(
    VietQrResponseDto qr,
    List<MemberAllocationDto> allocations,
  ) {
    _cancelTimer();
    state = ActiveVietQrPaymentState(
      activeQr: qr,
      committedAllocations: List.unmodifiable(allocations),
      completedReceipt: null,
      isPolling: true,
      isCheckingNow: false,
    );
    ref.invalidate(unreconciledContributionsProvider);

    final paymentId = qr.paymentId;
    _pollTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      _pollPaymentStatus(paymentId, manual: false);
    });
  }

  Future<bool> checkNow() async {
    final paymentId = state.activeQr?.paymentId;
    if (paymentId == null || paymentId.isEmpty) return false;
    return _pollPaymentStatus(paymentId, manual: true);
  }

  Future<bool> _pollPaymentStatus(
    String paymentId, {
    required bool manual,
  }) async {
    if (_checking || state.activeQr?.paymentId != paymentId) return false;
    _checking = true;
    if (manual) {
      state = state.copyWith(isCheckingNow: true);
    }
    try {
      final receipt = await ref
          .read(contributionRepositoryProvider)
          .getVietQrPaymentReceipt(paymentId);
      if (state.activeQr?.paymentId != paymentId) return false;
      if (receipt != null) {
        _cancelTimer();
        state = state.copyWith(
          clearActiveQr: true,
          completedReceipt: receipt,
          isPolling: false,
          isCheckingNow: false,
        );
        ref.invalidate(contributionUiProvider);
        ref.invalidate(myContributionHistoryProvider);
        ref.invalidate(unreconciledContributionsProvider);
        return true;
      }
      if (manual) {
        state = state.copyWith(isCheckingNow: false);
      }
      return false;
    } catch (_) {
      if (manual && state.activeQr?.paymentId == paymentId) {
        state = state.copyWith(isCheckingNow: false);
      }
      return false;
    } finally {
      _checking = false;
    }
  }

  void clearSession() {
    _cancelTimer();
    state = const ActiveVietQrPaymentState();
  }

  void consumeCompletedReceipt() {
    if (state.completedReceipt != null) {
      state = state.copyWith(clearCompletedReceipt: true);
    }
  }
}

final activeVietQrPaymentProvider =
    NotifierProvider<ActiveVietQrPaymentNotifier, ActiveVietQrPaymentState>(
      ActiveVietQrPaymentNotifier.new,
    );
