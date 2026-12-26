import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_typography.dart';
import '../../data/models/branch_models.dart';

import '../../../../core/l10n/app_translator.dart';

class RepresentativeHandoverResult {
  final bool confirmed;
  final String? replacementMemberId;

  const RepresentativeHandoverResult({
    required this.confirmed,
    this.replacementMemberId,
  });
}

/// Tìm chi nhánh khác mà [memberId] đang làm người đại diện trên cây phả hệ.
BranchTreeNodeDto? findBranchRepresentedByMember(
  BranchTreeNodeDto? root,
  String? memberId, {
  String? excludeBranchId,
}) {
  if (root == null || memberId == null || memberId.trim().isEmpty) {
    return null;
  }
  final targetId = memberId.trim();
  if (root.branchId != excludeBranchId &&
      root.representativeId?.trim() == targetId) {
    return root;
  }
  for (final child in root.children) {
    final found = findBranchRepresentedByMember(
      child,
      targetId,
      excludeBranchId: excludeBranchId,
    );
    if (found != null) return found;
  }
  return null;
}

/// Lọc thành viên đủ điều kiện làm người đại diện (còn sống & đã kích hoạt tài khoản).
List<BranchMemberItem> filterEligibleRepresentatives(
  List<BranchMemberItem> members, {
  String? currentRepresentativeId,
}) {
  return members.where((member) {
    if (!member.isDeceased && member.isActivated) return true;
    return currentRepresentativeId != null &&
        member.memberId == currentRepresentativeId;
  }).toList();
}

/// Định dạng nhãn hiển thị rõ Đời + Chi + trạng thái đại diện trong combobox.
String formatRepresentativeOptionLabel(
  BranchMemberItem member, {
  BranchTreeNodeDto? representedBranch,
}) {
  final parts = <String>[member.fullName, appTr('Đời ${member.generation}')];
  if (member.branchName != null && member.branchName!.trim().isNotEmpty) {
    parts.add(member.branchName!.trim());
  }
  final base = parts.join(' • ');
  if (representedBranch != null) {
    return appTr('$base (Đang đại diện ${representedBranch.branchName})');
  }
  if (member.isDeceased) {
    return appTr('$base (Đã mất)');
  }
  return base;
}

/// Tìm bậc Đời cao nhất (số Đời nhỏ nhất) trong danh sách thành viên còn sống & đã kích hoạt.
int? findHighestEligibleGeneration(List<BranchMemberItem> members) {
  int? highest;
  for (final member in members) {
    if (member.isDeceased || !member.isActivated) continue;
    if (highest == null || member.generation < highest) {
      highest = member.generation;
    }
  }
  return highest;
}

/// Hộp thoại cảnh báo & xác nhận khi chọn thành viên thuộc Đời thấp hơn
/// bậc Đời cao nhất đang còn sống & hoạt động.
Future<bool> showLowerGenerationConfirmDialog({
  required BuildContext context,
  required BranchMemberItem selectedMember,
  required int highestAvailableGeneration,
  required String targetBranchName,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => Dialog(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(height: 4, color: AppColors.amber),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.amberSoft,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.amber.withValues(alpha: 0.3),
                          ),
                        ),
                        child: const Icon(
                          Icons.warning_amber_rounded,
                          color: AppColors.amber,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          appTr('Cảnh Báo Thứ Bậc Đời'),
                          style: TextStyle(
                            fontFamily: AppTypography.serif,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: AppColors.amberSoft.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.amber.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Text(
                      appTr(
                            'Hiện vẫn còn thành viên Đời $highestAvailableGeneration đang hoạt động, ',
                          ) +
                          appTr(
                            'trong khi "${selectedMember.fullName}" thuộc Đời ${selectedMember.generation}.\n\n',
                          ) +
                          appTr(
                            'Bạn có chắc chắn muốn giao vai trò người đại diện "$targetBranchName" cho thành viên đời thấp hơn không?',
                          ),
                      style: const TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 13,
                        color: AppColors.ink,
                        height: 1.45,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(88, 42),
                        ),
                        child: Text(appTr('Hủy')),
                      ),
                      const SizedBox(width: 10),
                      FilledButton(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.amber,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(130, 42),
                        ),
                        child: Text(appTr('Vẫn tiếp tục')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
  return confirmed == true;
}

/// Hộp thoại xác nhận chuyển giao người đại diện khi thành viên được chọn
/// đang làm đại diện cho một chi nhánh khác.
Future<RepresentativeHandoverResult?> showRepresentativeHandoverDialog({
  required BuildContext context,
  required BranchMemberItem selectedMember,
  required BranchTreeNodeDto previousBranch,
  required String targetBranchName,
  required List<BranchMemberItem> clanMembers,
  required BranchTreeNodeDto? branchTree,
  int? highestAvailableGeneration,
}) {
  final eligibleReplacements =
      clanMembers.where((member) {
        if (member.isDeceased || !member.isActivated) return false;
        if (member.memberId == selectedMember.memberId) return false;
        final otherBranch = findBranchRepresentedByMember(
          branchTree,
          member.memberId,
          excludeBranchId: previousBranch.branchId,
        );
        return otherBranch == null;
      }).toList()..sort((a, b) {
        final aInPrev = a.branchId == previousBranch.branchId ? 0 : 1;
        final bInPrev = b.branchId == previousBranch.branchId ? 0 : 1;
        if (aInPrev != bInPrev) return aInPrev.compareTo(bInPrev);
        if (a.generation != b.generation) {
          return a.generation.compareTo(b.generation);
        }
        return a.fullName.compareTo(b.fullName);
      });

  String selectedReplacementId = '';

  return showDialog<RepresentativeHandoverResult>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => Dialog(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(height: 4, color: AppColors.amber),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.amberSoft,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.amber.withValues(alpha: 0.3),
                            ),
                          ),
                          child: const Icon(
                            Icons.swap_horiz_rounded,
                            color: AppColors.amber,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            appTr('Xác Nhận Chuyển Giao Đại Diện'),
                            style: TextStyle(
                              fontFamily: AppTypography.serif,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: AppColors.amberSoft.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.amber.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Text(
                        appTr(
                              '"${selectedMember.fullName}" (Đời ${selectedMember.generation}) hiện đang là người đại diện của "${previousBranch.branchName}".\n\n',
                            ) +
                            appTr(
                              'Khi xác nhận chuyển giao sang "$targetBranchName":\n',
                            ) +
                            appTr(
                              '• Gỡ vai trò đại diện ở "${previousBranch.branchName}" (tránh trùng vị trí).\n',
                            ) +
                            appTr(
                              '• Tự động chuyển hồ sơ chi sinh hoạt về "$targetBranchName".\n',
                            ) +
                            appTr(
                              '• Tự động chuyển quyền đăng nhập tương ứng sang tài khoản mới.',
                            ),
                        style: const TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 13,
                          color: AppColors.ink,
                          height: 1.45,
                        ),
                      ),
                    ),
                    if (highestAvailableGeneration != null &&
                        selectedMember.generation >
                            highestAvailableGeneration) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: AppColors.dangerSoft.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppColors.danger.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.info_outline_rounded,
                              color: AppColors.danger,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                appTr(
                                  'Lưu ý thứ bậc: Hiện vẫn còn thành viên Đời $highestAvailableGeneration đang hoạt động (người được chọn thuộc Đời ${selectedMember.generation}).',
                                ),
                                style: const TextStyle(
                                  fontFamily: AppTypography.sans,
                                  fontSize: 12.5,
                                  color: AppColors.danger,
                                  fontWeight: FontWeight.w500,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Text(
                      appTr(
                        'Người kế nhiệm cho "${previousBranch.branchName}" (Tùy chọn)',
                      ),
                      style: const TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: selectedReplacementId,
                      isExpanded: true,
                      menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
                      borderRadius: AppTheme.dropdownBorderRadius,
                      dropdownColor: AppColors.surface,
                      style: AppTheme.dropdownTextStyle,
                      icon: AppTheme.dropdownIcon,
                      decoration: const InputDecoration(
                        isDense: true,
                        prefixIcon: Icon(
                          Icons.person_add_alt_1_outlined,
                          size: 18,
                          color: AppColors.primary,
                        ),
                      ),
                      items: [
                        DropdownMenuItem(
                          value: '',
                          child: Text(
                            appTr('Tạm để trống (Chưa chỉ định)'),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        for (final member in eligibleReplacements)
                          DropdownMenuItem(
                            value: member.memberId,
                            child: Text(
                              formatRepresentativeOptionLabel(member),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (value) {
                        setDialogState(
                          () => selectedReplacementId = value ?? '',
                        );
                      },
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        OutlinedButton(
                          onPressed: () => Navigator.of(ctx).pop(null),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(88, 42),
                          ),
                          child: Text(appTr('Hủy')),
                        ),
                        const SizedBox(width: 10),
                        FilledButton(
                          onPressed: () => Navigator.of(ctx).pop(
                            RepresentativeHandoverResult(
                              confirmed: true,
                              replacementMemberId: selectedReplacementId.isEmpty
                                  ? null
                                  : selectedReplacementId,
                            ),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            minimumSize: const Size(150, 42),
                          ),
                          child: Text(appTr('Xác nhận chuyển giao')),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
