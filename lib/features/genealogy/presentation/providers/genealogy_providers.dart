import 'dart:async';

import '../../../auth/presentation/providers/profile_provider.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/storage/secure_token_storage.dart';
import '../../../../core/widgets/error_message_box.dart';
import '../../../auth/presentation/providers/auth_state_provider.dart';
import '../../domain/entities/family_branch.dart';
import '../../domain/repositories/genealogy_repository.dart';
import '../../data/models/branch_models.dart';
import '../../data/repositories/genealogy_repository_impl.dart';

import '../../../../core/l10n/app_translator.dart';

class RootBranchState {
  final bool isLoading;
  final bool isSaving;
  final String? errorMessage;
  final String? successMessage;
  final FamilyBranchDetail? branch;

  const RootBranchState({
    this.isLoading = false,
    this.isSaving = false,
    this.errorMessage,
    this.successMessage,
    this.branch,
  });

  RootBranchState copyWith({
    bool? isLoading,
    bool? isSaving,
    String? errorMessage,
    String? successMessage,
    FamilyBranchDetail? branch,
  }) {
    return RootBranchState(
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: errorMessage,
      successMessage: successMessage,
      branch: branch ?? this.branch,
    );
  }
}

class RootBranchNotifier extends Notifier<RootBranchState> {
  int _loadVersion = 0;

  GenealogyRepository get _repository => ref.read(genealogyRepositoryProvider);

  @override
  RootBranchState build() {
    ref.watch(privateSessionRevisionProvider);
    ref.watch(
      authStateProvider.select(
        (state) =>
            (accountId: state.user?.accountId, clanId: state.user?.clanId),
      ),
    );
    _loadVersion++;
    if (ref.read(authStateProvider).status == AuthStatus.unauthenticated) {
      return const RootBranchState(isLoading: false);
    }
    // Tự động tải thông tin nhánh gốc từ API backend theo phiên hiện tại
    Future.microtask(() => loadRootBranch());
    return const RootBranchState(isLoading: true);
  }

  /// Tải thông tin nhánh gốc từ Backend
  Future<void> loadRootBranch({bool silent = false}) async {
    if (ref.read(authStateProvider).status == AuthStatus.unauthenticated)
      return;
    final version = _loadVersion;
    if (!silent) {
      state = state.copyWith(isLoading: true, errorMessage: null);
    }
    try {
      final branch = await _repository.getRootBranch();
      if (version != _loadVersion) return;
      state = state.copyWith(
        isLoading: false,
        branch: branch,
        errorMessage: null,
      );
    } catch (e) {
      if (version != _loadVersion) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: formatErrorMessage(e),
      );
    }
  }

  /// Cập nhật thông tin nhánh gốc (PUT /api/v1/branches/root)
  Future<bool> updateRootBranch(UpdateRootBranchRequestDto request) async {
    state = state.copyWith(
      isSaving: true,
      errorMessage: null,
      successMessage: null,
    );
    try {
      final updated = await _repository.updateRootBranch(request);
      state = state.copyWith(
        isSaving: false,
        branch: updated,
        successMessage: appTr('Cập nhật nhánh gốc thành công!'),
      );
      // Invalidate tree & member providers to refresh cây phả hệ và chi sinh hoạt mới
      ref.invalidate(branchTreeProvider);
      ref.invalidate(branchMembersProvider);
      ref.invalidate(clanMembersProvider);
      return true;
    } catch (e) {
      state = state.copyWith(
        isSaving: false,
        errorMessage: formatErrorMessage(e),
      );
      return false;
    }
  }
}

final rootBranchProvider =
    NotifierProvider<RootBranchNotifier, RootBranchState>(() {
      return RootBranchNotifier();
    });

/// Provider tải toàn bộ cấu trúc cây phả hệ từ Backend API (kết nối trực tiếp GET /api/v1/branches/tree)
final branchTreeProvider = FutureProvider<BranchTreeNodeDto>((ref) async {
  ref.watch(privateSessionRevisionProvider);
  ref.watch(
    authStateProvider.select(
      (state) => (accountId: state.user?.accountId, clanId: state.user?.clanId),
    ),
  );
  if (ref.read(authStateProvider).status == AuthStatus.unauthenticated) {
    return Completer<BranchTreeNodeDto>().future;
  }
  final repository = ref.watch(genealogyRepositoryProvider);
  return await repository.getBranchTree();
}, retry: (_, _) => null);

/// Provider tải danh sách thành viên của một chi/nhánh cụ thể từ Backend API
final branchMembersProvider =
    FutureProvider.family<List<BranchMemberItem>, String>((
      ref,
      branchId,
    ) async {
      ref.watch(privateSessionRevisionProvider);
      ref.watch(
        authStateProvider.select(
          (state) =>
              (accountId: state.user?.accountId, clanId: state.user?.clanId),
        ),
      );
      if (ref.read(authStateProvider).status == AuthStatus.unauthenticated) {
        return const [];
      }
      final repository = ref.watch(genealogyRepositoryProvider);
      return await repository.getBranchMembers(branchId);
    }, retry: (_, _) => null);

/// Provider tải danh sách toàn bộ thành viên dòng họ từ Backend API
final clanMembersProvider = FutureProvider<List<BranchMemberItem>>((ref) async {
  ref.watch(
    authStateProvider.select(
      (state) => (accountId: state.user?.accountId, clanId: state.user?.clanId),
    ),
  );
  if (ref.read(authStateProvider).status == AuthStatus.unauthenticated) {
    return const [];
  }
  final repository = ref.watch(genealogyRepositoryProvider);
  return await repository.getClanMembers();
}, retry: (_, _) => null);

/// Provider lấy danh sách thành viên trong phả hệ để phục vụ combobox đóng góp & gán vai trò
final genealogyMemberListProvider = FutureProvider<List<BranchMemberItem>>((
  ref,
) async {
  return ref.watch(clanMembersProvider.future);
});

/// State quản lý tìm kiếm thành viên thông minh trên cây phả hệ (US-30, Task #112)
class MemberSearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';
  void set(String val) => state = val;
}

final memberSearchQueryProvider =
    NotifierProvider<MemberSearchQueryNotifier, String>(
      MemberSearchQueryNotifier.new,
    );

class MemberSearchGenerationNotifier extends Notifier<int?> {
  @override
  int? build() => null;
  void set(int? val) => state = val;
}

final memberSearchGenerationProvider =
    NotifierProvider<MemberSearchGenerationNotifier, int?>(
      MemberSearchGenerationNotifier.new,
    );

class MemberSearchBranchIdNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void set(String? val) => state = val;
}

final memberSearchBranchIdProvider =
    NotifierProvider<MemberSearchBranchIdNotifier, String?>(
      MemberSearchBranchIdNotifier.new,
    );

final memberSearchResultsProvider = FutureProvider<List<MemberSearchDto>>((
  ref,
) async {
  ref.watch(privateSessionRevisionProvider);
  if (ref.read(authStateProvider).status == AuthStatus.unauthenticated) {
    return const [];
  }
  final query = ref.watch(memberSearchQueryProvider);
  final gen = ref.watch(memberSearchGenerationProvider);
  final branchId = ref.watch(memberSearchBranchIdProvider);
  if (query.trim().isEmpty && gen == null && branchId == null) {
    return [];
  }
  final repo = ref.watch(genealogyRepositoryProvider);
  return repo.searchMembers(
    keyword: query.isNotEmpty ? query : null,
    generation: gen,
    branchId: branchId,
  );
});

/// Provider quản lý thao tác cập nhật tình trạng sinh/tử (US-27)
class LifeStatusActionNotifier extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncValue.data(null);

  Future<bool> updateLifeStatus({
    required String memberId,
    required UpdateLifeStatusRequestDto request,
    String? branchId,
  }) async {
    if (state.isLoading) return false;
    state = const AsyncValue.loading();
    try {
      final repo = ref.read(genealogyRepositoryProvider);
      await repo.updateLifeStatus(memberId: memberId, request: request);
      state = const AsyncValue.data(null);

      // Invalidate các provider liên quan để đồng bộ lại dữ liệu
      if (branchId != null) {
        ref.invalidate(branchMembersProvider(branchId));
      }
      ref.invalidate(branchTreeProvider);
      ref.invalidate(clanMembersProvider);
      ref.invalidate(genealogyMemberListProvider);
      ref.invalidate(memberSearchResultsProvider);
      ref.invalidate(profileProvider);

      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }
}

final lifeStatusActionProvider =
    NotifierProvider<LifeStatusActionNotifier, AsyncValue<void>>(
      LifeStatusActionNotifier.new,
    );
