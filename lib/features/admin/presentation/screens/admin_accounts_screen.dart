import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/security/rbac_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/error_message_box.dart';
import '../../../../core/widgets/heritage_card.dart';
import '../../../../core/widgets/heritage_empty_state.dart';
import '../../../../core/widgets/heritage_filter_bar.dart';
import '../../../../core/widgets/heritage_page_header.dart';
import '../../../../core/widgets/heritage_shell_scope.dart';
import '../../../../core/widgets/heritage_status_badge.dart';
import '../../data/models/admin_portal_models.dart';
import '../providers/admin_portal_providers.dart';

import '../../../../core/l10n/app_translator.dart';

class AdminAccountsScreen extends ConsumerStatefulWidget {
  const AdminAccountsScreen({super.key});

  @override
  ConsumerState<AdminAccountsScreen> createState() =>
      _AdminAccountsScreenState();
}

class _AdminAccountsScreenState extends ConsumerState<AdminAccountsScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _isMutating = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _displayAccountStatus(String status) {
    switch (status.toLowerCase()) {
      case 'active':
        return appTr('Đang hoạt động');
      case 'suspended':
        return appTr('Tạm ngưng');
      case 'deactivated':
        return appTr('Đã khóa');
      case 'pendingapproval':
      case 'pending_approval':
        return appTr('Chờ phê duyệt');
      default:
        return status;
    }
  }

  String _displayRoleName(String role) {
    switch (role) {
      case 'ROLE_ADMIN':
        return appTr('Quản trị viên');
      case 'ROLE_CLAN_HEAD':
        return appTr('Trưởng tộc');
      case 'ROLE_BRANCH_HEAD':
        return appTr('Trưởng chi');
      case 'ROLE_MEMBER':
        return appTr('Thành viên');
      default:
        return role;
    }
  }

  Future<void> _toggleAccountStatus(AdminAccountSummaryModel account) async {
    if (_isMutating) return;
    final nextStatus = account.isActive ? 'Suspended' : 'Active';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          account.isActive
              ? appTr('Khóa tài khoản?')
              : appTr('Mở khóa tài khoản?'),
        ),
        content: Text(
          account.isActive
              ? appTr(
                  'Tài khoản ${account.accountId} (${account.phoneNumber}) sẽ bị tạm khóa và đăng xuất khỏi các phiên hiện tại.',
                )
              : appTr(
                  'Tài khoản ${account.accountId} (${account.phoneNumber}) sẽ được kích hoạt trở lại.',
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(appTr('Hủy')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: account.isActive
                  ? AppColors.danger
                  : AppColors.emerald,
              foregroundColor: Colors.white,
            ),
            child: Text(account.isActive ? appTr('Khóa') : appTr('Mở khóa')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isMutating = true);
    try {
      await ref
          .read(adminPortalControllerProvider)
          .updateAccountStatus(account.accountId, nextStatus);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              account.isActive
                  ? appTr('Đã tạm khóa tài khoản ${account.accountId}.')
                  : appTr('Đã mở khóa tài khoản ${account.accountId}.'),
            ),
            backgroundColor: AppColors.emerald,
          ),
        );
      }
    } catch (err) {
      if (mounted) {
        await showErrorMessageBox(
          context: context,
          title: appTr('Cập nhật tài khoản thất bại'),
          error: err,
        );
      }
    } finally {
      if (mounted) setState(() => _isMutating = false);
    }
  }

  Future<void> _toggleAdminRole(AdminAccountSummaryModel account) async {
    if (_isMutating || (!account.hasAdminRole && !account.isActive)) return;
    final revoking = account.hasAdminRole;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          revoking
              ? appTr('Thu hồi quyền quản trị?')
              : appTr('Cấp quyền quản trị?'),
        ),
        content: Text(
          revoking
              ? appTr(
                  'Tài khoản ${account.accountId} sẽ mất quyền Quản trị viên hệ thống.',
                )
              : appTr(
                  'Tài khoản ${account.accountId} sẽ nhận toàn quyền Quản trị viên hệ thống trên đa dòng họ.',
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(appTr('Hủy')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: revoking ? AppColors.danger : AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: Text(revoking ? appTr('Thu hồi') : appTr('Cấp quyền')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isMutating = true);
    try {
      final controller = ref.read(adminPortalControllerProvider);
      if (revoking) {
        await controller.revokeAdminRole(account.accountId);
      } else {
        await controller.grantAdminRole(account.accountId);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              revoking
                  ? appTr('Đã thu hồi quyền quản trị từ ${account.accountId}.')
                  : appTr('Đã cấp quyền quản trị cho ${account.accountId}.'),
            ),
            backgroundColor: AppColors.emerald,
          ),
        );
      }
    } catch (err) {
      if (mounted) {
        await showErrorMessageBox(
          context: context,
          title: appTr('Cập nhật quyền thất bại'),
          error: err,
        );
      }
    } finally {
      if (mounted) setState(() => _isMutating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(dualRbacSessionProvider);
    final query = ref.watch(adminAccountsQueryProvider);
    final pageAsync = ref.watch(adminAccountsPageProvider);

    return Scaffold(
      backgroundColor: HeritageShellScope.scaffoldBackgroundColor(context),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isDesktop = constraints.maxWidth >= 900;
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(adminAccountsPageProvider);
              await ref.read(adminAccountsPageProvider.future);
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.symmetric(
                horizontal: isDesktop ? 28 : 16,
                vertical: isDesktop ? 24 : 16,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1320),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      HeritagePageHeader(
                        title: appTr('Quản Lý Tài Khoản Toàn Hệ Thống'),
                        subtitle: appTr(
                          'Tra cứu tài khoản các dòng họ, khóa / mở khóa và cấp hoặc thu hồi quyền quản trị.',
                        ),
                        actions: [
                          ElevatedButton.icon(
                            onPressed: () =>
                                ref.invalidate(adminAccountsPageProvider),
                            icon: const Icon(Icons.refresh, size: 16),
                            label: Text(appTr('Làm mới')),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      HeritageFilterBar(
                        wrapFilters: true,
                        searchController: _searchController,
                        onSearchChanged: (value) {
                          ref
                              .read(adminAccountsQueryProvider.notifier)
                              .setQuery(
                                query.copyWith(
                                  keyword: value.trim().isEmpty ? null : value,
                                  clearKeyword: value.trim().isEmpty,
                                  page: 0,
                                ),
                              );
                        },
                        filters: [
                          for (final option in [
                            (label: appTr('Mọi vai trò'), value: null),
                            (
                              label: appTr('Quản trị viên'),
                              value: 'ROLE_ADMIN',
                            ),
                            (
                              label: appTr('Trưởng tộc'),
                              value: 'ROLE_CLAN_HEAD',
                            ),
                            (
                              label: appTr('Trưởng chi'),
                              value: 'ROLE_BRANCH_HEAD',
                            ),
                            (label: appTr('Thành viên'), value: 'ROLE_MEMBER'),
                          ])
                            ChoiceChip(
                              label: Text(option.label),
                              selected: query.role == option.value,
                              onSelected: (_) {
                                ref
                                    .read(adminAccountsQueryProvider.notifier)
                                    .setQuery(
                                      query.copyWith(
                                        role: option.value,
                                        clearRole: option.value == null,
                                        page: 0,
                                      ),
                                    );
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final option in [
                            (label: appTr('Tất cả trạng thái'), value: null),
                            (label: appTr('Đang hoạt động'), value: 'Active'),
                            (label: appTr('Tạm ngưng'), value: 'Suspended'),
                            (label: appTr('Đã khóa'), value: 'Deactivated'),
                          ])
                            ChoiceChip(
                              label: Text(option.label),
                              selected: query.status == option.value,
                              onSelected: (_) {
                                ref
                                    .read(adminAccountsQueryProvider.notifier)
                                    .setQuery(
                                      query.copyWith(
                                        status: option.value,
                                        clearStatus: option.value == null,
                                        page: 0,
                                      ),
                                    );
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      pageAsync.when(
                        loading: () => const Padding(
                          padding: EdgeInsets.all(48),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        error: (err, _) => HeritageCard(
                          child: Text(
                            formatErrorMessage(err),
                            style: const TextStyle(color: AppColors.danger),
                          ),
                        ),
                        data: (pageData) {
                          if (pageData.items.isEmpty) {
                            return HeritageEmptyState(
                              icon: Icons.manage_accounts_outlined,
                              title: appTr('Không tìm thấy tài khoản phù hợp'),
                            );
                          }
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (constraints.maxWidth >= 1000)
                                HeritageCard(
                                  padding: EdgeInsets.zero,
                                  child: SizedBox(
                                    width: double.infinity,
                                    child: DataTable(
                                      horizontalMargin: 12,
                                      columnSpacing: 12,
                                      dataRowMaxHeight: double.infinity,
                                      columns: [
                                        DataColumn(label: Text(appTr('Mã TK'))),
                                        DataColumn(
                                          columnWidth: FlexColumnWidth(),
                                          label: Flexible(
                                            child: Text(
                                              appTr('Người dùng / Liên hệ'),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ),
                                        DataColumn(
                                          columnWidth: FlexColumnWidth(),
                                          label: Flexible(
                                            child: Text(
                                              appTr('Dòng họ'),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ),
                                        DataColumn(
                                          columnWidth: FlexColumnWidth(),
                                          label: Flexible(
                                            child: Text(
                                              appTr('Vai trò'),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ),
                                        DataColumn(
                                          label: Text(appTr('Trạng thái')),
                                        ),
                                        DataColumn(
                                          label: Text(appTr('Thao tác')),
                                        ),
                                      ],
                                      rows: pageData.items.map((acc) {
                                        final isSelf =
                                            acc.accountId == session.accountId;
                                        return DataRow(
                                          cells: [
                                            DataCell(Text(acc.accountId)),
                                            DataCell(
                                              Column(
                                                mainAxisSize: MainAxisSize.min,
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  Text(
                                                    acc.fullName.isNotEmpty
                                                        ? acc.fullName
                                                        : acc.phoneNumber,
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                  Text(
                                                    acc.email ??
                                                        acc.phoneNumber,
                                                    style: const TextStyle(
                                                      fontSize: 11.5,
                                                      color: AppColors
                                                          .inkSecondary,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            DataCell(
                                              acc.clanId == null
                                                  ? HeritageStatusBadge(
                                                      label: appTr(
                                                        'Toàn hệ thống',
                                                      ),
                                                      tone: HeritageBadgeTone
                                                          .gold,
                                                    )
                                                  : Text(
                                                      acc.clanName ??
                                                          acc.clanId!,
                                                    ),
                                            ),
                                            DataCell(
                                              Wrap(
                                                spacing: 4,
                                                runSpacing: 4,
                                                children: acc.roles
                                                    .map(
                                                      (r) => Chip(
                                                        label: Text(
                                                          _displayRoleName(r),
                                                          style:
                                                              const TextStyle(
                                                                fontSize: 10.5,
                                                              ),
                                                        ),
                                                        visualDensity:
                                                            VisualDensity
                                                                .compact,
                                                      ),
                                                    )
                                                    .toList(),
                                              ),
                                            ),
                                            DataCell(
                                              HeritageStatusBadge(
                                                label: _displayAccountStatus(
                                                  acc.accountStatus,
                                                ),
                                                tone: acc.isActive
                                                    ? HeritageBadgeTone.emerald
                                                    : HeritageBadgeTone.danger,
                                              ),
                                            ),
                                            DataCell(
                                              Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  OutlinedButton(
                                                    key: Key(
                                                      'account_status_btn_${acc.accountId}',
                                                    ),
                                                    onPressed:
                                                        (_isMutating ||
                                                            (isSelf &&
                                                                acc.isActive))
                                                        ? null
                                                        : () =>
                                                              _toggleAccountStatus(
                                                                acc,
                                                              ),
                                                    child: Text(
                                                      acc.isActive
                                                          ? appTr('Khóa')
                                                          : appTr('Mở khóa'),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 6),
                                                  ElevatedButton(
                                                    key: Key(
                                                      'account_admin_role_btn_${acc.accountId}',
                                                    ),
                                                    onPressed:
                                                        (_isMutating ||
                                                            (acc.hasAdminRole
                                                                ? isSelf
                                                                : !acc.isActive))
                                                        ? null
                                                        : () =>
                                                              _toggleAdminRole(
                                                                acc,
                                                              ),
                                                    style:
                                                        ElevatedButton.styleFrom(
                                                          backgroundColor:
                                                              acc.hasAdminRole
                                                              ? AppColors.danger
                                                              : AppColors
                                                                    .primary,
                                                          foregroundColor:
                                                              Colors.white,
                                                        ),
                                                    child: Text(
                                                      acc.hasAdminRole
                                                          ? appTr(
                                                              'Thu hồi Admin',
                                                            )
                                                          : appTr('Cấp Admin'),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        );
                                      }).toList(),
                                    ),
                                  ),
                                )
                              else
                                Column(
                                  children: [
                                    for (final acc in pageData.items) ...[
                                      Builder(
                                        builder: (_) {
                                          final isSelf =
                                              acc.accountId ==
                                              session.accountId;
                                          return HeritageCard(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment
                                                          .spaceBetween,
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        acc.fullName.isNotEmpty
                                                            ? acc.fullName
                                                            : acc.accountId,
                                                        style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.w700,
                                                        ),
                                                      ),
                                                    ),
                                                    HeritageStatusBadge(
                                                      label:
                                                          _displayAccountStatus(
                                                            acc.accountStatus,
                                                          ),
                                                      tone: acc.isActive
                                                          ? HeritageBadgeTone
                                                                .emerald
                                                          : HeritageBadgeTone
                                                                .danger,
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  '${acc.accountId} • ${acc.phoneNumber} • ${acc.clanId ?? appTr('Toàn hệ thống')}',
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    color:
                                                        AppColors.inkSecondary,
                                                  ),
                                                ),
                                                const SizedBox(height: 6),
                                                Wrap(
                                                  spacing: 4,
                                                  runSpacing: 4,
                                                  children: acc.roles
                                                      .map(
                                                        (r) => Chip(
                                                          label: Text(
                                                            _displayRoleName(r),
                                                            style:
                                                                const TextStyle(
                                                                  fontSize:
                                                                      10.5,
                                                                ),
                                                          ),
                                                          visualDensity:
                                                              VisualDensity
                                                                  .compact,
                                                        ),
                                                      )
                                                      .toList(),
                                                ),
                                                const SizedBox(height: 8),
                                                Wrap(
                                                  spacing: 8,
                                                  runSpacing: 8,
                                                  children: [
                                                    OutlinedButton(
                                                      onPressed:
                                                          (_isMutating ||
                                                              (isSelf &&
                                                                  acc.isActive))
                                                          ? null
                                                          : () =>
                                                                _toggleAccountStatus(
                                                                  acc,
                                                                ),
                                                      child: Text(
                                                        acc.isActive
                                                            ? appTr('Khóa')
                                                            : appTr('Mở khóa'),
                                                      ),
                                                    ),
                                                    ElevatedButton(
                                                      key: Key(
                                                        'account_admin_role_btn_${acc.accountId}',
                                                      ),
                                                      onPressed:
                                                          (_isMutating ||
                                                              (acc.hasAdminRole
                                                                  ? isSelf
                                                                  : !acc.isActive))
                                                          ? null
                                                          : () =>
                                                                _toggleAdminRole(
                                                                  acc,
                                                                ),
                                                      style:
                                                          ElevatedButton.styleFrom(
                                                            backgroundColor:
                                                                acc.hasAdminRole
                                                                ? AppColors
                                                                      .danger
                                                                : AppColors
                                                                      .primary,
                                                            foregroundColor:
                                                                Colors.white,
                                                          ),
                                                      child: Text(
                                                        acc.hasAdminRole
                                                            ? appTr(
                                                                'Thu hồi Admin',
                                                              )
                                                            : appTr(
                                                                'Cấp Admin',
                                                              ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          );
                                        },
                                      ),
                                      const SizedBox(height: 10),
                                    ],
                                  ],
                                ),
                              const SizedBox(height: 12),
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    appTr(
                                      'Tổng cộng: ${pageData.totalElements} tài khoản (Trang ${pageData.page + 1}/${pageData.totalPages <= 0 ? 1 : pageData.totalPages})',
                                    ),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.inkSecondary,
                                    ),
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        onPressed: pageData.page > 0
                                            ? () => ref
                                                  .read(
                                                    adminAccountsQueryProvider
                                                        .notifier,
                                                  )
                                                  .setQuery(
                                                    query.copyWith(
                                                      page: pageData.page - 1,
                                                    ),
                                                  )
                                            : null,
                                        icon: const Icon(Icons.chevron_left),
                                      ),
                                      IconButton(
                                        onPressed:
                                            pageData.page + 1 <
                                                (pageData.totalPages <= 0
                                                    ? 1
                                                    : pageData.totalPages)
                                            ? () => ref
                                                  .read(
                                                    adminAccountsQueryProvider
                                                        .notifier,
                                                  )
                                                  .setQuery(
                                                    query.copyWith(
                                                      page: pageData.page + 1,
                                                    ),
                                                  )
                                            : null,
                                        icon: const Icon(Icons.chevron_right),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
