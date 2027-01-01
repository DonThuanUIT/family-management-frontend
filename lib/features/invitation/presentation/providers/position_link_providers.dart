import 'dart:math';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/security/rbac_models.dart';
import '../../../../core/storage/secure_token_storage.dart';
import '../../../genealogy/data/models/branch_models.dart';
import '../../../genealogy/presentation/providers/genealogy_providers.dart';
import '../../data/models/invitation_management_models.dart';
import '../../data/models/position_link_models.dart';
import '../../data/repositories/position_link_repository_impl.dart';
import '../../domain/repositories/position_link_repository.dart';

import '../../../../core/l10n/app_translator.dart';

/// Item nhánh trong dropdown chọn chi
class BranchSelectItem {
  final String id;
  final String name;
  final String leaderName;
  final int baseGeneration;
  final String rootAncestor;
  final bool hasRepresentative;

  const BranchSelectItem({
    required this.id,
    required this.name,
    required this.leaderName,
    required this.baseGeneration,
    required this.rootAncestor,
    this.hasRepresentative = true,
  });

  int get minAllowedGeneration => computeMinGenerationForBranch(
    branchGenerationLevel: baseGeneration,
    hasRepresentative: hasRepresentative,
  );
}

/// Lọc cây chi nhánh theo phạm vi subtree mà [session] được phép quản lý mã mời.
/// - Trưởng tộc / Admin: toàn bộ cây chi nhánh.
/// - Trưởng chi (`ROLE_BRANCH_HEAD`): chỉ giữ lại các chi mình đại diện và các chi con cháu bên dưới.
List<BranchSelectItem> filterBranchTreeForSession(
  BranchTreeNodeDto root,
  DualRbacSession session,
) {
  final branches = <BranchSelectItem>[];
  final seenIds = <String>{};

  void addSubtree(BranchTreeNodeDto branch) {
    if (seenIds.add(branch.branchId)) {
      final hasRep =
          (branch.representativeId != null &&
              branch.representativeId!.trim().isNotEmpty) ||
          (branch.representativeName != null &&
              branch.representativeName!.trim().isNotEmpty);
      branches.add(
        BranchSelectItem(
          id: branch.branchId,
          name: branch.branchName,
          leaderName: branch.representativeName ?? appTr('Chưa có đại diện'),
          baseGeneration: branch.generationLevel,
          rootAncestor: branch.branchName,
          hasRepresentative: hasRep,
        ),
      );
    }
    for (final child in branch.children) {
      addSubtree(child);
    }
  }

  if (!session.isBranchScopedForInvitations) {
    addSubtree(root);
    return branches;
  }

  void collectManagedSubtrees(BranchTreeNodeDto node) {
    if (session.canManageBranch(
      branchId: node.branchId,
      representativeId: node.representativeId,
      representativeName: node.representativeName,
    )) {
      addSubtree(node);
      return;
    }
    for (final child in node.children) {
      collectManagedSubtrees(child);
    }
  }

  collectManagedSubtrees(root);
  return branches;
}

class ClanInvitesState {
  final List<BranchSelectItem> availableBranches;
  final String selectedBranchId;
  final String? selectedParentMemberId;
  final String memberName;
  final int generation;
  final String gender;
  final int validityDays;
  final bool isSubmitting;
  final String? errorMessage;
  final String? successMessage;
  final String currentShareableUrl;
  final String currentInviteCode;
  final bool hasCopied;
  final List<PositionLinkItemModel> issuedCodes;
  final String searchQuery;
  final bool? filterStatus; // null: all, true: activated, false: pending
  final InvitationCodeStatus?
  codeStatusFilter; // null: all, or active, usedUp, expired, revoked
  final int currentPage;
  final int itemsPerPage;

  const ClanInvitesState({
    this.availableBranches = const [],
    this.selectedBranchId = '',
    this.selectedParentMemberId,
    this.memberName = '',
    this.generation = 2,
    this.gender = 'Male',
    this.validityDays = 14,
    this.isSubmitting = false,
    this.errorMessage,
    this.successMessage,
    this.currentShareableUrl = '',
    this.currentInviteCode = '',
    this.hasCopied = false,
    this.issuedCodes = const [],
    this.searchQuery = '',
    this.filterStatus,
    this.codeStatusFilter,
    this.currentPage = 1,
    this.itemsPerPage = 8,
  });

  BranchSelectItem get selectedBranch {
    if (availableBranches.isEmpty) {
      return BranchSelectItem(
        id: '',
        name: appTr('Chưa có chi nhánh'),
        leaderName: '',
        baseGeneration: 0,
        rootAncestor: '',
      );
    }
    return availableBranches.firstWhere(
      (b) => b.id == selectedBranchId,
      orElse: () => availableBranches.first,
    );
  }

  int get activeCount =>
      issuedCodes.where((c) => c.status == InvitationCodeStatus.active).length;
  int get usedUpCount =>
      issuedCodes.where((c) => c.status == InvitationCodeStatus.usedUp).length;
  int get expiredCount =>
      issuedCodes.where((c) => c.status == InvitationCodeStatus.expired).length;
  int get revokedCount =>
      issuedCodes.where((c) => c.status == InvitationCodeStatus.revoked).length;

  List<PositionLinkItemModel> get filteredCodes {
    return issuedCodes.where((item) {
      if (codeStatusFilter != null && item.status != codeStatusFilter) {
        return false;
      }
      if (filterStatus != null && item.isActivated != filterStatus) {
        return false;
      }
      if (searchQuery.isNotEmpty) {
        final q = searchQuery.toLowerCase();
        final matchName = item.fullName.toLowerCase().contains(q);
        final matchCode = item.code.toLowerCase().contains(q);
        final matchBranch = item.branchName.toLowerCase().contains(q);
        return matchName || matchCode || matchBranch;
      }
      return true;
    }).toList();
  }

  int get totalPages {
    final count = filteredCodes.length;
    if (count == 0) return 1;
    return (count / itemsPerPage).ceil();
  }

  List<PositionLinkItemModel> get paginatedCodes {
    final list = filteredCodes;
    final startIndex = (currentPage - 1) * itemsPerPage;
    if (startIndex >= list.length) return [];
    final endIndex = min(startIndex + itemsPerPage, list.length);
    return list.sublist(startIndex, endIndex);
  }

  ClanInvitesState copyWith({
    List<BranchSelectItem>? availableBranches,
    String? selectedBranchId,
    String? Function()? selectedParentMemberId,
    String? memberName,
    int? generation,
    String? gender,
    int? validityDays,
    bool? isSubmitting,
    String? errorMessage,
    String? successMessage,
    String? currentShareableUrl,
    String? currentInviteCode,
    bool? hasCopied,
    List<PositionLinkItemModel>? issuedCodes,
    String? searchQuery,
    bool? Function()? filterStatus,
    InvitationCodeStatus? Function()? codeStatusFilter,
    int? currentPage,
    int? itemsPerPage,
  }) {
    return ClanInvitesState(
      availableBranches: availableBranches ?? this.availableBranches,
      selectedBranchId: selectedBranchId ?? this.selectedBranchId,
      selectedParentMemberId: selectedParentMemberId != null
          ? selectedParentMemberId()
          : this.selectedParentMemberId,
      memberName: memberName ?? this.memberName,
      generation: generation ?? this.generation,
      gender: gender ?? this.gender,
      validityDays: validityDays ?? this.validityDays,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: errorMessage,
      successMessage: successMessage,
      currentShareableUrl: currentShareableUrl ?? this.currentShareableUrl,
      currentInviteCode: currentInviteCode ?? this.currentInviteCode,
      hasCopied: hasCopied ?? this.hasCopied,
      issuedCodes: issuedCodes ?? this.issuedCodes,
      searchQuery: searchQuery ?? this.searchQuery,
      filterStatus: filterStatus != null ? filterStatus() : this.filterStatus,
      codeStatusFilter: codeStatusFilter != null
          ? codeStatusFilter()
          : this.codeStatusFilter,
      currentPage: currentPage ?? this.currentPage,
      itemsPerPage: itemsPerPage ?? this.itemsPerPage,
    );
  }
}

final clanInvitesProvider =
    NotifierProvider<ClanInvitesNotifier, ClanInvitesState>(() {
      return ClanInvitesNotifier();
    });

class ClanInvitesNotifier extends Notifier<ClanInvitesState> {
  PositionLinkRepository get _repository =>
      ref.read(positionLinkRepositoryProvider);

  @override
  ClanInvitesState build() {
    ref.watch(privateSessionRevisionProvider);
    return const ClanInvitesState();
  }

  Future<void> loadInitialData([String? initialBranchId]) async {
    await _loadBranches(initialBranchId);
    await _loadIssuedCodes();
  }

  Future<void> _loadBranches(String? initialBranchId) async {
    try {
      final tree = await ref.read(branchTreeProvider.future);
      if (!ref.mounted) return;
      final session = ref.read(dualRbacSessionProvider);
      final branches = filterBranchTreeForSession(tree, session);

      if (branches.isEmpty) {
        state = state.copyWith(
          availableBranches: const [],
          selectedBranchId: '',
          selectedParentMemberId: () => null,
        );
        return;
      }

      final preferred = initialBranchId ?? state.selectedBranchId;
      final resolvedBranchId = branches.any((branch) => branch.id == preferred)
          ? preferred
          : branches.first.id;
      final resolvedBranch = branches.firstWhere(
        (b) => b.id == resolvedBranchId,
        orElse: () => branches.first,
      );
      final minGen = resolvedBranch.minAllowedGeneration;
      state = state.copyWith(
        availableBranches: branches,
        selectedBranchId: resolvedBranchId,
        selectedParentMemberId: () => null,
        generation: minGen,
      );
    } catch (_) {
      if (ref.mounted) {
        state = state.copyWith(
          errorMessage: appTr('Không thể tải danh sách chi nhánh.'),
        );
      }
    }
  }

  String _normalizeShareableUrl(String rawUrl, String code) {
    final trimmed = rawUrl.trim();
    if (kIsWeb &&
        (trimmed.isEmpty || trimmed.startsWith('http://localhost:3000/'))) {
      return '${Uri.base.origin}/#/join?code=${Uri.encodeQueryComponent(code.trim())}';
    }
    return trimmed;
  }

  Future<void> _loadIssuedCodes() async {
    try {
      final codes = await _repository.getIssuedPositionLinks();
      if (!ref.mounted) return;
      final session = ref.read(dualRbacSessionProvider);
      final allowedBranchIds = state.availableBranches
          .map((b) => b.id.trim())
          .where((id) => id.isNotEmpty)
          .toSet();
      final scopedCodes = session.isBranchScopedForInvitations
          ? codes
                .where(
                  (item) => allowedBranchIds.contains(item.branchId.trim()),
                )
                .toList()
          : codes;
      final normalizedCodes = scopedCodes
          .map(
            (item) => item.copyWith(
              shareableUrl: _normalizeShareableUrl(
                item.shareableUrl,
                item.code,
              ),
            ),
          )
          .toList();
      state = state.copyWith(
        issuedCodes: normalizedCodes,
        errorMessage: state.errorMessage,
      );
    } catch (_) {
      if (ref.mounted) {
        state = state.copyWith(
          errorMessage: appTr('Không thể tải danh sách mã mời.'),
        );
      }
    }
  }

  void setSelectedBranch(String branchId) {
    final target = state.availableBranches.firstWhere(
      (b) => b.id == branchId,
      orElse: () => state.selectedBranch,
    );
    state = state.copyWith(
      selectedBranchId: branchId,
      selectedParentMemberId: () => null,
      generation: target.minAllowedGeneration,
    );
  }

  void setSelectedParentMember(String? memberId, {int? parentGeneration}) {
    final normalized = (memberId == null || memberId.trim().isEmpty)
        ? null
        : memberId.trim();
    final minAllowed = state.selectedBranch.minAllowedGeneration;
    final nextGen = (parentGeneration != null)
        ? (parentGeneration + 1 < minAllowed
              ? minAllowed
              : parentGeneration + 1)
        : state.generation;
    state = state.copyWith(
      selectedParentMemberId: () => normalized,
      generation: nextGen,
    );
  }

  void setMemberName(String name) {
    state = state.copyWith(memberName: name);
  }

  void setGeneration(int gen) {
    state = state.copyWith(generation: gen, selectedParentMemberId: () => null);
  }

  void setGender(String gender) {
    state = state.copyWith(gender: gender);
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query, currentPage: 1);
  }

  void setStatusFilter(bool? status) {
    state = state.copyWith(filterStatus: () => status, currentPage: 1);
  }

  void setCodeStatusFilter(InvitationCodeStatus? status) {
    state = state.copyWith(codeStatusFilter: () => status, currentPage: 1);
  }

  /// Thu hồi mã mời (PATCH /api/v1/invitations/{inviteCode}/deactivate - US-34)
  Future<bool> deactivateInvite(String inviteCode) async {
    state = state.copyWith(
      isSubmitting: true,
      errorMessage: null,
      successMessage: null,
    );
    try {
      await _repository.deactivateInvite(inviteCode);
      final updated = state.issuedCodes.map((item) {
        if (item.code == inviteCode) {
          return item.copyWith(isActive: false);
        }
        return item;
      }).toList();
      state = state.copyWith(
        isSubmitting: false,
        issuedCodes: updated,
        successMessage: appTr('Đã thu hồi mã mời $inviteCode thành công!'),
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: appTr('Lỗi khi thu hồi mã mời: ${e.toString()}'),
      );
      return false;
    }
  }

  /// Gia hạn mã mời (PATCH /api/v1/invitations/{inviteCode} - US-34)
  Future<bool> extendInvite(
    String inviteCode, {
    int additionalDays = 30,
    int? newMaxUses,
  }) async {
    state = state.copyWith(
      isSubmitting: true,
      errorMessage: null,
      successMessage: null,
    );
    try {
      final targetIndex = state.issuedCodes.indexWhere(
        (i) => i.code == inviteCode,
      );
      final targetItem = targetIndex != -1
          ? state.issuedCodes[targetIndex]
          : null;
      final currentExpiry = targetItem?.expiresAt ?? DateTime.now();
      final baseDate = currentExpiry.isAfter(DateTime.now())
          ? currentExpiry
          : DateTime.now();
      final newExpiry = baseDate.add(Duration(days: additionalDays));

      final targetMaxUses =
          newMaxUses ??
          ((targetItem?.maxUses ?? 1) < 10 ? 10 : targetItem!.maxUses + 5);
      final req = UpdateInvitationRequestDto(
        isActive: true,
        validityDays: additionalDays,
        maxUses: targetMaxUses,
        expiresAt: newExpiry,
      );
      await _repository.updateInvite(inviteCode, req);

      final updatedList = targetIndex != -1
          ? state.issuedCodes.map((item) {
              if (item.code == inviteCode) {
                return item.copyWith(
                  isActive: true,
                  expiresAt: newExpiry,
                  maxUses: targetMaxUses,
                );
              }
              return item;
            }).toList()
          : state.issuedCodes;

      state = state.copyWith(
        isSubmitting: false,
        issuedCodes: updatedList,
        successMessage: appTr(
          'Đã gia hạn mã $inviteCode thêm $additionalDays ngày thành công!',
        ),
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: appTr(
          'Không thể gia hạn mã mời. Vui lòng kiểm tra thời hạn và số lượt dùng.',
        ),
      );
      return false;
    }
  }

  /// Tạo mã mời chung gia phả (POST /api/v1/invitations/general - US-16 & US-34)
  Future<bool> createGeneralInvite({
    String? targetBranchId,
    int maxUses = 10,
    int validityDays = 30,
  }) async {
    final session = ref.read(dualRbacSessionProvider);
    final normalizedBranchId = targetBranchId?.trim();
    if (session.isBranchScopedForInvitations) {
      final isAllowedBranch =
          normalizedBranchId != null &&
          normalizedBranchId.isNotEmpty &&
          state.availableBranches.any((b) => b.id == normalizedBranchId);
      if (!isAllowedBranch) {
        state = state.copyWith(
          errorMessage: appTr(
            'Trưởng chi chỉ được tạo mã mời chung trong phạm vi chi nhánh mình quản lý.',
          ),
        );
        return false;
      }
    }

    state = state.copyWith(
      isSubmitting: true,
      errorMessage: null,
      successMessage: null,
    );
    try {
      final req = CreateGeneralInviteRequestDto(
        targetBranchId: normalizedBranchId,
        maxUses: maxUses,
        validityDays: validityDays,
      );
      final rawItem = await _repository.createGeneralInvite(req);
      final normalizedUrl = _normalizeShareableUrl(
        rawItem.shareableUrl,
        rawItem.code,
      );
      final newItem = rawItem.copyWith(shareableUrl: normalizedUrl);
      state = state.copyWith(
        isSubmitting: false,
        issuedCodes: [newItem, ...state.issuedCodes],
        currentShareableUrl: normalizedUrl,
        currentInviteCode: newItem.code,
        currentPage: 1,
        successMessage: appTr(
          'Đã tạo mã mời chung mới "${newItem.code}" thành công!',
        ),
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: appTr('Lỗi khi tạo mã mời mới: ${e.toString()}'),
      );
      return false;
    }
  }

  /// Tái tạo / cấp mã mới thay thế mã cũ (POST /api/v1/invitations/{inviteCode}/regenerate - US-34)
  Future<bool> regenerateInvite(
    String inviteCode, {
    int validityDays = 30,
    int maxUses = 10,
  }) async {
    state = state.copyWith(
      isSubmitting: true,
      errorMessage: null,
      successMessage: null,
    );
    try {
      final req = UpdateInvitationRequestDto(
        validityDays: validityDays,
        maxUses: maxUses,
      );
      final rawItem = await _repository.regenerateInvite(
        inviteCode,
        request: req,
      );
      final normalizedUrl = _normalizeShareableUrl(
        rawItem.shareableUrl,
        rawItem.code,
      );
      final newItem = rawItem.copyWith(shareableUrl: normalizedUrl);

      final updatedList = state.issuedCodes.map((item) {
        if (item.code == inviteCode) {
          return newItem;
        }
        return item;
      }).toList();

      state = state.copyWith(
        isSubmitting: false,
        issuedCodes: updatedList,
        currentShareableUrl: normalizedUrl,
        currentInviteCode: newItem.code,
        successMessage: appTr(
          'Đã tái tạo và cấp mã mới "${newItem.code}" thay thế mã cũ!',
        ),
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: appTr('Lỗi khi tái tạo mã mời: ${e.toString()}'),
      );
      return false;
    }
  }

  void setPage(int page) {
    if (page >= 1 && page <= state.totalPages) {
      state = state.copyWith(currentPage: page);
    }
  }

  Future<void> copyShareableLink() async {
    final textToCopy = state.currentInviteCode.isNotEmpty
        ? state.currentInviteCode
        : state.currentShareableUrl;
    if (textToCopy.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: textToCopy));
    state = state.copyWith(hasCopied: true);
    Future.delayed(const Duration(milliseconds: 2500), () {
      state = state.copyWith(hasCopied: false);
    });
  }

  /// Tạo hồ sơ ảo và sinh mã liên kết vị trí (POST /api/v1/branches/{branchId}/virtual-members - US-18)
  Future<bool> createVirtualMemberAndGenerateCode() async {
    if (!state.availableBranches.any(
      (branch) => branch.id == state.selectedBranchId,
    )) {
      state = state.copyWith(errorMessage: appTr('Vui lòng chọn chi nhánh.'));
      return false;
    }
    final trimmedName = state.memberName.trim();
    if (trimmedName.isEmpty) {
      state = state.copyWith(
        errorMessage: appTr('Vui lòng nhập tên thành viên dự kiến'),
      );
      return false;
    }

    state = state.copyWith(
      isSubmitting: true,
      errorMessage: null,
      successMessage: null,
    );

    try {
      final req = CreateVirtualMemberRequestDto(
        fullName: trimmedName,
        gender: state.gender,
        generation: state.generation,
        validityDays: state.validityDays,
        parentMemberId: state.selectedParentMemberId,
      );

      final result = await _repository.createVirtualMember(
        branchId: state.selectedBranchId,
        request: req,
      );

      final newCode = result.positionLinkCode.inviteCode;
      final fallbackUrl = result.positionLinkCode.shareableUrl.isNotEmpty
          ? result.positionLinkCode.shareableUrl
          : 'https://familyfund.app/join?clan=${result.member.clanId}&code=$newCode';
      final newUrl = _normalizeShareableUrl(fallbackUrl, newCode);

      final newItem = PositionLinkItemModel(
        code: newCode,
        branchId: result.member.branchId,
        branchName: result.member.branchName.isNotEmpty
            ? result.member.branchName
            : state.selectedBranch.name.split(' - ').first,
        generation: result.member.generation,
        fullName: result.member.fullName,
        issuedBy: appTr('Trưởng Tộc / Trưởng Chi'),
        createdAt: DateTime.now(),
        isActivated: false,
        shareableUrl: newUrl,
        targetMemberId: result.member.memberId,
        expiresAt: DateTime.tryParse(result.positionLinkCode.expiresAt ?? '')
            ?.toLocal(),
        maxUses: result.positionLinkCode.maxUses,
      );

      state = state.copyWith(
        isSubmitting: false,
        currentShareableUrl: newUrl,
        currentInviteCode: newCode,
        successMessage: appTr(
          'Đã tạo hồ sơ chờ sẵn và phát hành mã liên kết $newCode thành công!',
        ),
        issuedCodes: [newItem, ...state.issuedCodes],
        currentPage: 1,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: appTr('Không thể tạo hồ sơ và mã liên kết: $e'),
      );
      return false;
    }
  }
}
