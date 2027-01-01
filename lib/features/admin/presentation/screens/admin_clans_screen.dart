import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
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

class AdminClansScreen extends ConsumerStatefulWidget {
  const AdminClansScreen({super.key});

  @override
  ConsumerState<AdminClansScreen> createState() => _AdminClansScreenState();
}

class _AdminClansScreenState extends ConsumerState<AdminClansScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _isMutating = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _toggleClanStatus(AdminClanSummaryModel clan) async {
    if (_isMutating) return;
    final nextStatus = clan.isActive ? 'Suspended' : 'Active';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          clan.isActive
              ? appTr('Xác nhận tạm ngưng dòng họ?')
              : appTr('Xác nhận kích hoạt dòng họ?'),
        ),
        content: Text(
          clan.isActive
              ? appTr(
                  'Dòng họ "${clan.clanName}" (${clan.clanId}) sẽ chuyển sang trạng thái tạm ngưng.',
                )
              : appTr(
                  'Dòng họ "${clan.clanName}" (${clan.clanId}) sẽ được kích hoạt trở lại.',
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
              backgroundColor: clan.isActive
                  ? AppColors.danger
                  : AppColors.emerald,
              foregroundColor: Colors.white,
            ),
            child: Text(
              clan.isActive ? appTr('Tạm ngưng') : appTr('Kích hoạt'),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isMutating = true);
    try {
      await ref
          .read(adminPortalControllerProvider)
          .updateClanStatus(clan.clanId, nextStatus);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              clan.isActive
                  ? appTr(
                      'Đã chuyển dòng họ ${clan.clanId} sang trạng thái tạm ngưng.',
                    )
                  : appTr('Đã kích hoạt lại dòng họ ${clan.clanId}.'),
            ),
            backgroundColor: AppColors.emerald,
          ),
        );
      }
    } catch (err) {
      if (mounted) {
        await showErrorMessageBox(
          context: context,
          title: appTr('Cập nhật trạng thái thất bại'),
          error: err,
        );
      }
    } finally {
      if (mounted) setState(() => _isMutating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(adminClansQueryProvider);
    final pageAsync = ref.watch(adminClansPageProvider);
    final selectedClanId = ref.watch(adminSelectedClanIdProvider);

    return Scaffold(
      backgroundColor: HeritageShellScope.scaffoldBackgroundColor(context),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isDesktop = constraints.maxWidth >= 900;
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(adminClansPageProvider);
              await ref.read(adminClansPageProvider.future);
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
                        title: appTr('Quản lý dòng họ'),
                        subtitle: appTr(
                          'Giám sát trạng thái hoạt động, số lượng thành viên và số dư quỹ chung của từng dòng họ.',
                        ),
                        actions: [
                          if (selectedClanId != null &&
                              selectedClanId.isNotEmpty)
                            OutlinedButton.icon(
                              onPressed: () => ref
                                  .read(adminPortalControllerProvider)
                                  .selectTargetClan(null),
                              icon: const Icon(Icons.public, size: 16),
                              label: Text(appTr('Chế độ toàn hệ thống')),
                            ),
                          ElevatedButton.icon(
                            onPressed: () =>
                                ref.invalidate(adminClansPageProvider),
                            icon: const Icon(Icons.refresh, size: 16),
                            label: Text(appTr('Làm mới')),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      if (selectedClanId != null &&
                          selectedClanId.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.primarySoft,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.primary.withAlpha(80),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.info_outline,
                                color: AppColors.primary,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  appTr(
                                    'Đang làm việc với dòng họ: $selectedClanId',
                                  ),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      HeritageFilterBar(
                        searchController: _searchController,
                        onSearchChanged: (value) {
                          ref
                              .read(adminClansQueryProvider.notifier)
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
                            (label: appTr('Tất cả'), value: null),
                            (label: appTr('Đang hoạt động'), value: 'Active'),
                            (label: appTr('Tạm ngưng'), value: 'Suspended'),
                          ])
                            ChoiceChip(
                              label: Text(option.label),
                              selected: query.status == option.value,
                              onSelected: (_) {
                                ref
                                    .read(adminClansQueryProvider.notifier)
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
                              icon: Icons.assured_workload_outlined,
                              title: appTr('Không tìm thấy dòng họ phù hợp'),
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
                                        DataColumn(
                                          label: Text(appTr('Mã dòng họ')),
                                        ),
                                        DataColumn(
                                          columnWidth: FlexColumnWidth(),
                                          label: Flexible(
                                            child: Text(
                                              appTr('Tên dòng họ'),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ),
                                        DataColumn(
                                          label: Text(appTr('Thành viên')),
                                        ),
                                        DataColumn(
                                          label: Text(appTr('Tài khoản')),
                                        ),
                                        DataColumn(
                                          label: Text(appTr('Sự kiện')),
                                        ),
                                        DataColumn(
                                          columnWidth: FlexColumnWidth(),
                                          label: Flexible(
                                            child: Text(
                                              appTr('Quỹ chung'),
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
                                      rows: pageData.items
                                          .map(
                                            (clan) => DataRow(
                                              cells: [
                                                DataCell(Text(clan.clanId)),
                                                DataCell(Text(clan.clanName)),
                                                DataCell(
                                                  Text('${clan.memberCount}'),
                                                ),
                                                DataCell(
                                                  Text('${clan.accountCount}'),
                                                ),
                                                DataCell(
                                                  Text('${clan.eventCount}'),
                                                ),
                                                DataCell(
                                                  Text(
                                                    AppFormatters.formatVnd(
                                                      clan.currentFundBalance,
                                                    ),
                                                  ),
                                                ),
                                                DataCell(
                                                  HeritageStatusBadge(
                                                    label: clan.isActive
                                                        ? appTr(
                                                            'Đang hoạt động',
                                                          )
                                                        : appTr('Tạm ngưng'),
                                                    tone: clan.isActive
                                                        ? HeritageBadgeTone
                                                              .emerald
                                                        : HeritageBadgeTone
                                                              .danger,
                                                  ),
                                                ),
                                                DataCell(
                                                  Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      TextButton(
                                                        onPressed: () => ref
                                                            .read(
                                                              adminPortalControllerProvider,
                                                            )
                                                            .selectTargetClan(
                                                              clan.clanId,
                                                            ),
                                                        child: Text(
                                                          selectedClanId ==
                                                                  clan.clanId
                                                              ? appTr(
                                                                  'Đang chọn',
                                                                )
                                                              : appTr(
                                                                  'Chọn làm việc',
                                                                ),
                                                        ),
                                                      ),
                                                      const SizedBox(width: 4),
                                                      OutlinedButton(
                                                        onPressed: _isMutating
                                                            ? null
                                                            : () =>
                                                                  _toggleClanStatus(
                                                                    clan,
                                                                  ),
                                                        child: Text(
                                                          clan.isActive
                                                              ? appTr(
                                                                  'Tạm ngưng',
                                                                )
                                                              : appTr(
                                                                  'Kích hoạt',
                                                                ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          )
                                          .toList(),
                                    ),
                                  ),
                                )
                              else
                                Column(
                                  children: [
                                    for (final clan in pageData.items) ...[
                                      HeritageCard(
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
                                                    clan.clanName,
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: AppColors.ink,
                                                    ),
                                                  ),
                                                ),
                                                HeritageStatusBadge(
                                                  label: clan.isActive
                                                      ? appTr('Đang hoạt động')
                                                      : appTr('Tạm ngưng'),
                                                  tone: clan.isActive
                                                      ? HeritageBadgeTone
                                                            .emerald
                                                      : HeritageBadgeTone
                                                            .danger,
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              appTr(
                                                '${clan.clanId} • ${clan.memberCount} thành viên • ${clan.accountCount} tài khoản • ${clan.eventCount} sự kiện',
                                              ),
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: AppColors.inkSecondary,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              appTr(
                                                'Quỹ chung: ${AppFormatters.formatVnd(clan.currentFundBalance)}',
                                              ),
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            const SizedBox(height: 10),
                                            Wrap(
                                              spacing: 8,
                                              runSpacing: 8,
                                              children: [
                                                OutlinedButton(
                                                  onPressed: () => ref
                                                      .read(
                                                        adminPortalControllerProvider,
                                                      )
                                                      .selectTargetClan(
                                                        clan.clanId,
                                                      ),
                                                  child: Text(
                                                    selectedClanId ==
                                                            clan.clanId
                                                        ? appTr('Đang chọn')
                                                        : appTr(
                                                            'Chọn làm việc',
                                                          ),
                                                  ),
                                                ),
                                                ElevatedButton(
                                                  onPressed: _isMutating
                                                      ? null
                                                      : () => _toggleClanStatus(
                                                          clan,
                                                        ),
                                                  style:
                                                      ElevatedButton.styleFrom(
                                                        backgroundColor:
                                                            clan.isActive
                                                            ? AppColors.danger
                                                            : AppColors.emerald,
                                                        foregroundColor:
                                                            Colors.white,
                                                      ),
                                                  child: Text(
                                                    clan.isActive
                                                        ? appTr('Tạm ngưng')
                                                        : appTr('Kích hoạt'),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                    ],
                                  ],
                                ),
                              const SizedBox(height: 12),
                              _PaginationRow(
                                page: pageData.page,
                                totalPages: pageData.totalPages,
                                totalElements: pageData.totalElements,
                                onPageChanged: (nextPage) {
                                  ref
                                      .read(adminClansQueryProvider.notifier)
                                      .setQuery(query.copyWith(page: nextPage));
                                },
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

class _PaginationRow extends StatelessWidget {
  final int page;
  final int totalPages;
  final int totalElements;
  final ValueChanged<int> onPageChanged;

  const _PaginationRow({
    required this.page,
    required this.totalPages,
    required this.totalElements,
    required this.onPageChanged,
  });

  @override
  Widget build(BuildContext context) {
    final safeTotalPages = totalPages <= 0 ? 1 : totalPages;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          appTr(
            'Tổng cộng: $totalElements bản ghi (Trang ${page + 1}/$safeTotalPages)',
          ),
          style: const TextStyle(fontSize: 12, color: AppColors.inkSecondary),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              onPressed: page > 0 ? () => onPageChanged(page - 1) : null,
              icon: const Icon(Icons.chevron_left),
            ),
            IconButton(
              onPressed: page + 1 < safeTotalPages
                  ? () => onPageChanged(page + 1)
                  : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ],
    );
  }
}
