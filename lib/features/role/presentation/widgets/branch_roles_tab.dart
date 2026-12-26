import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/adaptive_modal.dart';
import '../../data/models/role_models.dart';
import '../providers/role_providers.dart';
import 'assign_role_bottom_sheet.dart';
import 'revoke_role_dialog.dart';

import '../../../../core/l10n/app_translator.dart';

class BranchRolesTab extends ConsumerWidget {
  const BranchRolesTab({super.key});

  void _openAssign(BuildContext context, String branchId) {
    showAdaptiveSheetOrDialog(
      context: context,
      maxDesktopWidth: 600,
      builder: (_) => AssignRoleBottomSheet(
        initialScope: RoleScopeType.branch,
        initialTargetId: branchId,
      ),
    );
  }

  void _openRevoke(BuildContext context, BranchRoleOverviewModel branch) {
    showDialog(
      context: context,
      builder: (_) => RevokeRoleDialog(
        memberId: branch.representativeMemberId ?? '',
        memberName: branch.representativeFullName ?? appTr('Trưởng Chi'),
        roleCode: AssignableRoleCode.roleBranchHead.code,
        roleDisplayName: appTr('Trưởng Chi / Nhánh'),
        scopeType: RoleScopeType.branch,
        scopeId: branch.branchId,
        scopeName: branch.branchName,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roleState = ref.watch(roleManagementProvider);
    final branches = roleState.overview?.branches ?? [];
    final isDesktop = isDesktopViewport(context);

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 24 : 16,
        vertical: isDesktop ? 16 : 12,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1160),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Rule info box
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.surfaceSubtle),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: AppColors.primary,
                      size: 18,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            appTr('Quy Ước Bổ Nhiệm Trưởng Chi'),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              color: AppColors.ink,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            appTr(
                              'Trưởng Chi (ROLE_BRANCH_HEAD) đại diện cho nhánh phụ trách phả hệ và thu chi nội bộ chi. Bắt buộc thành viên phải có tài khoản đã kích hoạt (Active).',
                            ),
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.inkSecondary,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              if (roleState.isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                )
              else if (branches.isEmpty)
                Container(
                  padding: const EdgeInsets.all(32),
                  alignment: Alignment.center,
                  child: Text(
                    appTr('Chưa có dữ liệu chi nhánh dòng họ.'),
                    style: TextStyle(fontSize: 13, color: AppColors.inkMuted),
                  ),
                )
              else if (!isDesktop)
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: branches.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final branch = branches[index];
                    return _buildBranchCard(context, branch, index + 1);
                  },
                )
              else
                _buildDesktopBranchGrid(context, branches),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDesktopBranchGrid(
    BuildContext context,
    List<BranchRoleOverviewModel> branches,
  ) {
    final rows = <Widget>[];
    for (int i = 0; i < branches.length; i += 2) {
      final first = branches[i];
      final second = (i + 1 < branches.length) ? branches[i + 1] : null;
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _buildBranchCard(context, first, i + 1)),
            const SizedBox(width: 14),
            Expanded(
              child: second != null
                  ? _buildBranchCard(context, second, i + 2)
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      );
      if (i + 2 < branches.length) {
        rows.add(const SizedBox(height: 12));
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }

  Widget _buildBranchCard(
    BuildContext context,
    BranchRoleOverviewModel branch,
    int index,
  ) {
    final hasRep = branch.hasRepresentative;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasRep ? AppColors.surfaceSubtle : AppColors.borderStrong,
          style: hasRep ? BorderStyle.solid : BorderStyle.solid,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(42, 42, 42, 0.03),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header: Branch Name & Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: AppColors.goldBright.withAlpha(50),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$index',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.goldText,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        branch.branchName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 2.5,
                ),
                decoration: BoxDecoration(
                  color: hasRep ? AppColors.emeraldSoft : AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  hasRep ? appTr('Đã Bổ Nhiệm') : appTr('Khuyết Trưởng Chi'),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: hasRep ? AppColors.emerald : AppColors.danger,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 18, color: AppColors.surfaceSubtle),

          // Body: Representative Details or Empty prompt
          if (hasRep)
            LayoutBuilder(
              builder: (context, constraints) {
                final repRow = Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.primarySoft,
                      foregroundColor: AppColors.primary,
                      child: Text(
                        branch.representativeFullName!.isNotEmpty
                            ? branch.representativeFullName![0].toUpperCase()
                            : '?',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            branch.representativeFullName!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Wrap(
                            spacing: 4,
                            runSpacing: 2,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (branch.generationLevel != null)
                                Text(
                                  appTr('Đời ${branch.generationLevel} •'),
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    color: AppColors.inkSecondary,
                                  ),
                                ),
                              const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.check_circle,
                                    size: 11,
                                    color: AppColors.emerald,
                                  ),
                                  SizedBox(width: 2),
                                  Text(
                                    'TK Active',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.emerald,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                );

                final actionButtons = Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _openAssign(context, branch.branchId),
                      icon: const Icon(Icons.sync_alt, size: 14),
                      label: Text(appTr('Đổi')),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        minimumSize: const Size(54, 34),
                        textStyle: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        side: const BorderSide(color: AppColors.border),
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      tooltip: appTr('Thu hồi vai trò Trưởng Chi'),
                      onPressed: () => _openRevoke(context, branch),
                      icon: const Icon(Icons.remove_moderator, size: 18),
                      color: AppColors.danger,
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.primarySoft,
                        padding: const EdgeInsets.all(6),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ],
                );

                if (constraints.maxWidth < 380) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      repRow,
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: actionButtons,
                      ),
                    ],
                  );
                }

                return Row(
                  children: [
                    Expanded(child: repRow),
                    const SizedBox(width: 8),
                    actionButtons,
                  ],
                );
              },
            )
          else
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    appTr('Chưa bổ nhiệm người đại diện quản lý chi nhánh'),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontStyle: FontStyle.italic,
                      color: AppColors.inkMuted,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: () => _openAssign(context, branch.branchId),
                  icon: const Icon(Icons.add, size: 14),
                  label: Text(appTr('Bổ Nhiệm')),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    minimumSize: const Size(80, 32),
                    textStyle: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
