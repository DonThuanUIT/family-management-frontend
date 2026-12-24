import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/error_message_box.dart';
import '../../../../core/widgets/heritage_card.dart';
import '../../../../core/widgets/heritage_empty_state.dart';
import '../../../../core/widgets/heritage_page_header.dart';
import '../../../../core/widgets/heritage_shell_scope.dart';
import '../../../../core/widgets/heritage_status_badge.dart';
import '../../data/models/admin_portal_models.dart';
import '../providers/admin_portal_providers.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardAsync = ref.watch(adminDashboardProvider);
    final selectedClanId = ref.watch(adminSelectedClanIdProvider);

    return Scaffold(
      backgroundColor: HeritageShellScope.scaffoldBackgroundColor(context),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isDesktop = constraints.maxWidth >= 900;
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(adminDashboardProvider);
              await ref.read(adminDashboardProvider.future);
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
                        title: 'Cổng Quản Trị Hệ Thống',
                        subtitle: 'Theo dõi toàn cảnh đa dòng họ, tài khoản, quỹ chung và vận hành sao lưu CSDL.',
                        badges: [
                          const HeritageStatusBadge(
                            label: 'Quản trị hệ thống',
                            tone: HeritageBadgeTone.gold,
                          ),
                          if (selectedClanId != null &&
                              selectedClanId.isNotEmpty)
                            HeritageStatusBadge(
                              label: 'Đang chọn: $selectedClanId',
                              tone: HeritageBadgeTone.emerald,
                            ),
                        ],
                        actions: [
                          if (selectedClanId != null &&
                              selectedClanId.isNotEmpty)
                            OutlinedButton.icon(
                              onPressed: () async {
                                await ref
                                    .read(adminPortalControllerProvider)
                                    .selectTargetClan(null);
                              },
                              icon: const Icon(Icons.public, size: 16),
                              label: const Text('Về toàn hệ thống'),
                            ),
                          ElevatedButton.icon(
                            onPressed: () =>
                                ref.invalidate(adminDashboardProvider),
                            icon: const Icon(Icons.refresh, size: 16),
                            label: const Text('Làm mới'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      dashboardAsync.when(
                        loading: () => const Padding(
                          padding: EdgeInsets.all(48),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        error: (err, _) => HeritageCard(
                          child: Column(
                            children: [
                              Text(
                                formatErrorMessage(err),
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: AppColors.danger),
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: () =>
                                    ref.invalidate(adminDashboardProvider),
                                icon: const Icon(Icons.refresh),
                                label: const Text('Thử lại'),
                              ),
                            ],
                          ),
                        ),
                        data: (summary) => _DashboardBody(
                          summary: summary,
                          isDesktop: isDesktop,
                          selectedClanId: selectedClanId,
                        ),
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

class _DashboardBody extends ConsumerWidget {
  final AdminDashboardSummaryModel summary;
  final bool isDesktop;
  final String? selectedClanId;

  const _DashboardBody({
    required this.summary,
    required this.isDesktop,
    required this.selectedClanId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kpis = [
      HeritageKpiCard(
        label: 'Tổng Dòng Họ',
        value: '${summary.totalClans}',
        subtitle:
            '${summary.activeClans} hoạt động • ${summary.suspendedClans} tạm ngưng',
        icon: Icons.assured_workload_outlined,
      ),
      HeritageKpiCard(
        label: 'Tổng Tài Khoản',
        value: '${summary.totalAccounts}',
        subtitle:
            '${summary.activeAccounts} hoạt động • ${summary.totalGlobalAdmins} admin',
        icon: Icons.manage_accounts_outlined,
      ),
      HeritageKpiCard(
        label: 'Tổng Thành Viên',
        value: '${summary.totalMembers}',
        subtitle:
            '${summary.totalEvents} sự kiện • ${summary.totalAuditLogs} nhật ký',
        icon: Icons.groups_outlined,
      ),
      HeritageKpiCard(
        label: 'Tổng Quỹ Chung',
        value: AppFormatters.formatVnd(summary.totalCommonFundBalance),
        subtitle: 'Cộng dồn số dư sổ cái các dòng họ',
        icon: Icons.account_balance_wallet_outlined,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isDesktop)
          Row(
            children: [
              for (int i = 0; i < kpis.length; i++) ...[
                Expanded(child: kpis[i]),
                if (i < kpis.length - 1) const SizedBox(width: 12),
              ],
            ],
          )
        else
          Column(
            children: [
              for (int i = 0; i < kpis.length; i++) ...[
                kpis[i],
                if (i < kpis.length - 1) const SizedBox(height: 10),
              ],
            ],
          ),
        const SizedBox(height: AppSpacing.lg),
        const Text(
          'Tác Vụ Quản Trị Nhanh',
          style: TextStyle(
            fontFamily: AppTypography.sans,
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _QuickNavCard(
              icon: Icons.assured_workload_outlined,
              title: 'Quản Lý Dòng Họ',
              subtitle: 'Tra cứu, tạm ngưng / kích hoạt, chọn ngữ cảnh',
              onTap: () => context.go('/admin/clans'),
              width: isDesktop ? 290 : double.infinity,
            ),
            _QuickNavCard(
              icon: Icons.manage_accounts_outlined,
              title: 'Quản lý tài khoản',
              subtitle: 'Khóa / mở khóa & cấp / thu hồi quyền quản trị',
              onTap: () => context.go('/admin/accounts'),
              width: isDesktop ? 290 : double.infinity,
            ),
            _QuickNavCard(
              icon: Icons.backup_outlined,
              title: 'Sao lưu & khôi phục dữ liệu',
              subtitle: 'Tạo bản sao lưu mã hóa & chạy thử khôi phục',
              onTap: () => context.go('/admin/backups'),
              width: isDesktop ? 290 : double.infinity,
            ),
            _QuickNavCard(
              icon: Icons.history_edu_outlined,
              title: 'Lịch sử thao tác',
              subtitle: 'Tra cứu lịch sử thao tác trên toàn hệ thống',
              onTap: () => context.go('/audit-logs'),
              width: isDesktop ? 290 : double.infinity,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        HeritageCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Dòng Họ Gần Đây',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.go('/admin/clans'),
                    child: const Text('Xem tất cả'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (summary.recentClans.isEmpty)
                const HeritageEmptyState(
                  icon: Icons.assured_workload_outlined,
                  title: 'Chưa có dòng họ nào',
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: summary.recentClans.length,
                  separatorBuilder: (_, _) =>
                      const Divider(height: 16, color: AppColors.border),
                  itemBuilder: (context, index) {
                    final clan = summary.recentClans[index];
                    final isSelected = selectedClanId == clan.clanId;
                    return Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  clan.clanName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.ink,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                HeritageStatusBadge(
                                  label: clan.isActive
                                      ? 'Hoạt động'
                                      : 'Tạm ngưng',
                                  tone: clan.isActive
                                      ? HeritageBadgeTone.emerald
                                      : HeritageBadgeTone.danger,
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${clan.clanId} • ${clan.memberCount} thành viên • ${clan.accountCount} tài khoản • Quỹ: ${AppFormatters.formatVnd(clan.currentFundBalance)}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.inkSecondary,
                              ),
                            ),
                          ],
                        ),
                        OutlinedButton.icon(
                          onPressed: () async {
                            await ref
                                .read(adminPortalControllerProvider)
                                .selectTargetClan(
                                  isSelected ? null : clan.clanId,
                                );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    isSelected
                                        ? 'Đã trở về chế độ toàn hệ thống.'
                                        : 'Đã chọn dòng họ làm việc: ${clan.clanName} (${clan.clanId}).',
                                  ),
                                ),
                              );
                            }
                          },
                          icon: Icon(
                            isSelected ? Icons.check_circle : Icons.swap_horiz,
                            size: 16,
                          ),
                          label: Text(
                            isSelected ? 'Đang chọn' : 'Chọn làm việc',
                          ),
                        ),
                      ],
                    );
                  },
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuickNavCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final double width;

  const _QuickNavCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.width,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: HeritageCard(
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.primary, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
