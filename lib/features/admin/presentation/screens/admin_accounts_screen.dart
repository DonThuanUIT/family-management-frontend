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

  Future<void> _toggleAccountStatus(AdminAccountSummaryModel account) async {
    if (_isMutating) return;
    final nextStatus = account.isActive ? 'Suspended' : 'Active';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          account.isActive ? 'Khóa tài khoản?' : 'Mở khóa tài khoản?',
        ),
        content: Text(
          account.isActive
              ? 'Tài khoản ${account.accountId} (${account.phoneNumber}) sẽ bị tạm khóa và đăng xuất khỏi các phiên hiện tại.'
              : 'Tài khoản ${account.accountId} (${account.phoneNumber}) sẽ được kích hoạt trở lại.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: account.isActive
                  ? AppColors.danger
                  : AppColors.emerald,
              foregroundColor: Colors.white,
            ),
            child: Text(account.isActive ? 'Khóa' : 'Mở khóa'),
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
              'Đã cập nhật trạng thái tài khoản ${account.accountId} sang $nextStatus.',
            ),
            backgroundColor: AppColors.emerald,
          ),
        );
      }
    } catch (err) {
      if (mounted) {
        await showErrorMessageBox(
          context: context,
          title: 'Cập nhật tài khoản thất bại',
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
          revoking ? 'Thu hồi quyền quản trị?' : 'Cấp quyền quản trị?',
        ),
        content: Text(
          revoking
              ? 'Tài khoản ${account.accountId} sẽ mất quyền Quản trị viên hệ thống.'
              : 'Tài khoản ${account.accountId} sẽ nhận toàn quyền Quản trị viên hệ thống trên đa dòng họ.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: revoking ? AppColors.danger : AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: Text(revoking ? 'Thu hồi' : 'Cấp quyền'),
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
                  ? 'Đã thu hồi quyền quản trị từ ${account.accountId}.'
                  : 'Đã cấp quyền quản trị cho ${account.accountId}.',
            ),
            backgroundColor: AppColors.emerald,
          ),
        );
      }
    } catch (err) {
      if (mounted) {
        await showErrorMessageBox(
          context: context,
          title: 'Cập nhật quyền thất bại',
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
          return SingleChildScrollView(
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
                    const HeritagePageHeader(
                      title: 'Quản Lý Tài Khoản Toàn Hệ Thống',
                      subtitle: 'Tra cứu tài khoản các dòng họ, khóa / mở khóa và cấp hoặc thu hồi quyền quản trị.',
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
                        for (final option in const [
                          (label: 'Mọi vai trò', value: null),
                          (label: 'Quản trị viên', value: 'ROLE_ADMIN'),
                          (label: 'ROLE_CLAN_HEAD', value: 'ROLE_CLAN_HEAD'),
                          (
                            label: 'ROLE_BRANCH_HEAD',
                            value: 'ROLE_BRANCH_HEAD',
                          ),
                          (label: 'ROLE_MEMBER', value: 'ROLE_MEMBER'),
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
                        for (final option in const [
                          (label: 'Tất cả trạng thái', value: null),
                          (label: 'Đang hoạt động', value: 'Active'),
                          (label: 'Suspended', value: 'Suspended'),
                          (label: 'Đã khóa', value: 'Deactivated'),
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
                          return const HeritageEmptyState(
                            icon: Icons.manage_accounts_outlined,
                            title: 'Không tìm thấy tài khoản phù hợp',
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
                                    columns: const [
                                      DataColumn(label: Text('Mã TK')),
                                      DataColumn(
                                        columnWidth: FlexColumnWidth(),
                                        label: Flexible(
                                          child: Text(
                                            'Người dùng / Liên hệ',
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ),
                                      DataColumn(
                                        columnWidth: FlexColumnWidth(),
                                        label: Flexible(
                                          child: Text(
                                            'Dòng họ',
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ),
                                      DataColumn(
                                        columnWidth: FlexColumnWidth(),
                                        label: Flexible(
                                          child: Text(
                                            'Vai trò',
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ),
                                      DataColumn(label: Text('Trạng thái')),
                                      DataColumn(label: Text('Thao tác')),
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
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                                Text(
                                                  acc.email ?? acc.phoneNumber,
                                                  style: const TextStyle(
                                                    fontSize: 11.5,
                                                    color:
                                                        AppColors.inkSecondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          DataCell(
                                            acc.clanId == null
                                                ? const HeritageStatusBadge(
                                                    label: 'Toàn hệ thống',
                                                    tone:
                                                        HeritageBadgeTone.gold,
                                                  )
                                                : Text(
                                                    acc.clanName ?? acc.clanId!,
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
                                                        r,
                                                        style: const TextStyle(
                                                          fontSize: 10.5,
                                                        ),
                                                      ),
                                                      visualDensity:
                                                          VisualDensity.compact,
                                                    ),
                                                  )
                                                  .toList(),
                                            ),
                                          ),
                                          DataCell(
                                            HeritageStatusBadge(
                                              label: acc.accountStatus,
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
                                                        ? 'Khóa'
                                                        : 'Mở khóa',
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
                                                      : () => _toggleAdminRole(
                                                          acc,
                                                        ),
                                                  style:
                                                      ElevatedButton.styleFrom(
                                                        backgroundColor:
                                                            acc.hasAdminRole
                                                            ? AppColors.danger
                                                            : AppColors.primary,
                                                        foregroundColor:
                                                            Colors.white,
                                                      ),
                                                  child: Text(
                                                    acc.hasAdminRole
                                                        ? 'Thu hồi Admin'
                                                        : 'Cấp Admin',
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
                                            acc.accountId == session.accountId;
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
                                                    label: acc.accountStatus,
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
                                                '${acc.accountId} • ${acc.phoneNumber} • ${acc.clanId ?? "Toàn hệ thống"}',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  color: AppColors.inkSecondary,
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
                                                          r,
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
                                                          ? 'Khóa'
                                                          : 'Mở khóa',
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
                                                              ? AppColors.danger
                                                              : AppColors
                                                                    .primary,
                                                          foregroundColor:
                                                              Colors.white,
                                                        ),
                                                    child: Text(
                                                      acc.hasAdminRole
                                                          ? 'Thu hồi Admin'
                                                          : 'Cấp Admin',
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
                                  'Tổng cộng: ${pageData.totalElements} tài khoản (Trang ${pageData.page + 1}/${pageData.totalPages <= 0 ? 1 : pageData.totalPages})',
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
          );
        },
      ),
    );
  }
}
