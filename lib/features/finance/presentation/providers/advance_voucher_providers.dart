import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/security/rbac_models.dart';
import '../../../../core/widgets/error_message_box.dart';
import '../../../auth/presentation/providers/auth_state_provider.dart';

import '../../data/models/advance_voucher_models.dart';
import '../../data/repositories/advance_voucher_repository_impl.dart';
import '../../domain/repositories/advance_voucher_repository.dart';

class TaskAdvanceVouchersState {
  final bool isLoading;
  final String? errorMessage;
  final List<AdvanceVoucherModel> vouchers;

  const TaskAdvanceVouchersState({
    this.isLoading = false,
    this.errorMessage,
    this.vouchers = const [],
  });

  int get totalAmount => vouchers.fold(0, (sum, v) => sum + v.advanceAmount);

  int get totalDisbursedAmount => vouchers
      .where((v) => v.isDisbursed || v.isSettled)
      .fold(0, (sum, v) => sum + v.advanceAmount);

  bool get hasPendingDisbursement =>
      vouchers.any((v) => v.isPendingDisbursement);

  AdvanceVoucherModel? get latestPendingVoucher {
    final list = vouchers.where((v) => v.isPendingDisbursement).toList();
    return list.isNotEmpty ? list.first : null;
  }

  AdvanceVoucherModel? get latestDisbursedVoucher {
    final list = vouchers.where((v) => v.isDisbursed).toList();
    return list.isNotEmpty ? list.first : null;
  }

  AdvanceVoucherModel? get latestSubmittableVoucher {
    for (final v in vouchers) {
      if (v.status == AdvanceVoucherStatusEnum.unsettled ||
          v.status == AdvanceVoucherStatusEnum.overdue) {
        return v;
      }
    }
    return null;
  }

  AdvanceVoucherModel? get latestPendingReviewVoucher {
    for (final v in vouchers) {
      if (v.status == AdvanceVoucherStatusEnum.pendingReview) {
        return v;
      }
    }
    return null;
  }

  TaskAdvanceVouchersState copyWith({
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    List<AdvanceVoucherModel>? vouchers,
  }) {
    return TaskAdvanceVouchersState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      vouchers: vouchers ?? this.vouchers,
    );
  }
}

class TaskAdvanceVouchersNotifier extends Notifier<TaskAdvanceVouchersState> {
  final String taskId;

  TaskAdvanceVouchersNotifier(this.taskId);

  int _loadSequence = 0;

  AdvanceVoucherRepository get _repository =>
      ref.read(advanceVoucherRepositoryProvider);

  @override
  TaskAdvanceVouchersState build() {
    final session = ref.watch(
      dualRbacSessionProvider.select((s) => (s.accountId, s.memberId)),
    );
    final auth = ref.watch(
      authStateProvider.select(
        (s) => (status: s.status, isAuthenticated: s.isAuthenticated),
      ),
    );
    if (auth.status == AuthStatus.unauthenticated) {
      return const TaskAdvanceVouchersState(isLoading: false);
    }
    Future.microtask(() {
      if (!ref.mounted) return;
      if (ref.read(authStateProvider).status == AuthStatus.unauthenticated) {
        return;
      }
      loadVouchers();
    });
    return const TaskAdvanceVouchersState(isLoading: true);
  }

  Future<void> loadVouchers() async {
    if (ref.read(authStateProvider).status == AuthStatus.unauthenticated) {
      return;
    }
    final sequence = ++_loadSequence;
    if (!ref.mounted) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final list = await _repository.getAdvanceVouchers(taskId: taskId);
      if (!ref.mounted || sequence != _loadSequence) return;
      state = state.copyWith(
        isLoading: false,
        vouchers: list,
        clearError: true,
      );
    } catch (e) {
      if (!ref.mounted || sequence != _loadSequence) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: formatErrorMessage(e),
      );
    }
  }

  Future<AdvanceVoucherModel> createVoucher(
    CreateAdvanceVoucherRequestDto request,
  ) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final created = await _repository.createAdvanceVoucher(request);
      if (ref.mounted) {
        state = state.copyWith(
          isLoading: false,
          vouchers: [created, ...state.vouchers],
          clearError: true,
        );
      }
      return created;
    } catch (e) {
      if (ref.mounted) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: formatErrorMessage(e),
        );
      }
      rethrow;
    }
  }

  Future<AdvanceVoucherModel> confirmDisbursement(
    String voucherId, {
    String? notes,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final updated = await _repository.confirmDisbursement(
        voucherId,
        ConfirmDisbursementRequestDto(notes: notes),
      );
      if (ref.mounted) {
        final updatedList = state.vouchers.map((v) {
          return v.advanceVoucherId == voucherId ? updated : v;
        }).toList();

        state = state.copyWith(
          isLoading: false,
          vouchers: updatedList,
          clearError: true,
        );
      }
      return updated;
    } catch (e) {
      if (ref.mounted) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: formatErrorMessage(e),
        );
      }
      rethrow;
    }
  }
}

final taskAdvanceVouchersProvider = NotifierProvider.autoDispose
    .family<TaskAdvanceVouchersNotifier, TaskAdvanceVouchersState, String>(
      TaskAdvanceVouchersNotifier.new,
    );
