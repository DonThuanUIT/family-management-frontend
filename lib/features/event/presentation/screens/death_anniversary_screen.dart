import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/security/rbac_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/heritage_shell_scope.dart';
import '../../../shared/presentation/widgets/heritage_nav_bar.dart';
import '../../data/models/death_anniversary_models.dart';
import '../providers/death_anniversary_providers.dart';
import '../widgets/create_event_sheet.dart';

import '../../../../core/l10n/app_translator.dart';

class DeathAnniversaryScreen extends ConsumerStatefulWidget {
  const DeathAnniversaryScreen({super.key});

  @override
  ConsumerState<DeathAnniversaryScreen> createState() =>
      _DeathAnniversaryScreenState();
}

class _DeathAnniversaryScreenState
    extends ConsumerState<DeathAnniversaryScreen> {
  final Set<String> _expandedMemberIds = <String>{};

  static const List<int> _windowOptions = [14, 30, 60, 90];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(deathAnniversaryProvider.notifier).loadUpcoming();
    });
  }

  void _toggleReminderHistory(String memberId) {
    setState(() {
      if (_expandedMemberIds.contains(memberId)) {
        _expandedMemberIds.remove(memberId);
      } else {
        _expandedMemberIds.add(memberId);
        ref
            .read(deathAnniversaryProvider.notifier)
            .loadRemindersForMember(memberId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(deathAnniversaryProvider);
    final notifier = ref.read(deathAnniversaryProvider.notifier);
    final session = ref.watch(dualRbacSessionProvider);
    final isDesktop = MediaQuery.sizeOf(context).width >= 900;
    final canTriggerScan = session.isClanHead || session.isAdmin;
    final canCreateEvent = session.canManageEventLifecycleAndPersonnel;

    return Scaffold(
      backgroundColor: HeritageShellScope.scaffoldBackgroundColor(context),
      appBar: HeritageShellScope.appBarOrNull(
        context,
        const HeritageNavBar(currentRoute: '/death-anniversaries'),
      ),
      bottomNavigationBar: const HeritageBottomNavBar(
        currentRoute: '/death-anniversaries',
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: isDesktop ? 28 : 16,
          vertical: 20,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1160),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(canTriggerScan, state, notifier),
                const SizedBox(height: 16),
                _buildToolbar(state, notifier),
                const SizedBox(height: 16),
                if (state.scanMessage != null) ...[
                  _buildStatusBanner(
                    message: state.scanMessage!,
                    isError: false,
                  ),
                  const SizedBox(height: 14),
                ],
                if (state.errorMessage != null) ...[
                  _buildStatusBanner(
                    message: state.errorMessage!,
                    isError: true,
                    onRetry: () => notifier.loadUpcoming(),
                  ),
                  const SizedBox(height: 14),
                ],
                _buildSummaryCards(state, isDesktop),
                const SizedBox(height: 20),
                if (state.isLoading && state.anniversaries.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (state.anniversaries.isEmpty)
                  _buildEmptyState(state.windowDays)
                else
                  Column(
                    children: [
                      for (final item in state.anniversaries) ...[
                        _AnniversaryCard(
                          item: item,
                          canCreateEvent: canCreateEvent,
                          isExpanded: _expandedMemberIds.contains(
                            item.memberId,
                          ),
                          isLoadingReminders:
                              state.loadingRemindersMemberId == item.memberId,
                          reminders: state.remindersByMemberId[item.memberId],
                          onToggleReminders: () =>
                              _toggleReminderHistory(item.memberId),
                          onCreateEvent: () {
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (_) =>
                                  CreateEventSheet.fromDeathAnniversary(item),
                            );
                          },
                        ),
                        const SizedBox(height: 12),
                      ],
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(
    bool canTriggerScan,
    DeathAnniversaryState state,
    DeathAnniversaryNotifier notifier,
  ) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 12,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              appTr('Lịch & Nhắc Ngày Giỗ Âm Lịch'),
              style: TextStyle(
                fontFamily: AppTypography.serif,
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppColors.ink,
              ),
            ),
            SizedBox(height: 4),
            Text(
              appTr(
                'Tự động đối chiếu ngày giỗ Âm lịch với lịch Dương và nhắc nhở trước mốc 14 ngày & 3 ngày.',
              ),
              style: TextStyle(fontSize: 13.5, color: AppColors.inkSecondary),
            ),
          ],
        ),
        if (canTriggerScan)
          ElevatedButton.icon(
            key: const Key('trigger_anniversary_scan_btn'),
            onPressed: state.isScanning ? null : notifier.triggerManualScan,
            icon: state.isScanning
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.notifications_active_outlined, size: 18),
            label: Text(
              state.isScanning
                  ? appTr('Đang đối chiếu...')
                  : appTr('Quét & Gửi Nhắc Giỗ'),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildToolbar(
    DeathAnniversaryState state,
    DeathAnniversaryNotifier notifier,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 10,
        runSpacing: 10,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              Text(
                appTr('Khoảng thời gian:'),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.inkSecondary,
                ),
              ),
              for (final days in _windowOptions)
                ChoiceChip(
                  label: Text(appTr('$days ngày')),
                  selected: state.windowDays == days,
                  onSelected: state.isLoading
                      ? null
                      : (_) => notifier.loadUpcoming(days: days),
                  selectedColor: AppColors.primarySoft,
                  labelStyle: TextStyle(
                    fontSize: 12.5,
                    fontWeight: state.windowDays == days
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: state.windowDays == days
                        ? AppColors.primary
                        : AppColors.inkSecondary,
                  ),
                ),
            ],
          ),
          OutlinedButton.icon(
            onPressed: state.isLoading ? null : () => notifier.loadUpcoming(),
            icon: const Icon(Icons.refresh_rounded, size: 17),
            label: Text(appTr('Làm mới')),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBanner({
    required String message,
    required bool isError,
    VoidCallback? onRetry,
  }) {
    final bgColor = isError ? const Color(0xFFFFDAD6) : const Color(0xFFE8F5E9);
    final borderColor = isError
        ? const Color(0xFFBA1A1A)
        : const Color(0xFF2E7D32);
    final textColor = isError
        ? const Color(0xFF93000A)
        : const Color(0xFF1B5E20);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Icon(
            isError ? Icons.error_outline : Icons.check_circle_outline,
            color: borderColor,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: textColor,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: Text(appTr('Thử lại'))),
        ],
      ),
    );
  }

  Widget _buildSummaryCards(DeathAnniversaryState state, bool isDesktop) {
    final cards = [
      _SummaryKpiCard(
        title: appTr('Ngày giỗ sắp tới'),
        value: '${state.anniversaries.length}',
        subtitle: appTr('Trong ${state.windowDays} ngày tới'),
        icon: Icons.calendar_month_outlined,
        accentColor: AppColors.primary,
      ),
      _SummaryKpiCard(
        title: appTr('Trong mốc nhắc (≤ 14 ngày)'),
        value: '${state.dueMilestoneCount}',
        subtitle: appTr('Mốc nhắc trước 14 ngày & 3 ngày'),
        icon: Icons.alarm_on_outlined,
        accentColor: AppColors.amber,
      ),
      _SummaryKpiCard(
        title: appTr('Đã gửi nhắc nhở'),
        value: '${state.remindedCount}',
        subtitle: appTr('Ghi nhận trên hệ thống thông báo'),
        icon: Icons.mark_email_read_outlined,
        accentColor: AppColors.emerald,
      ),
    ];

    if (isDesktop) {
      return Row(
        children: [
          for (int i = 0; i < cards.length; i++) ...[
            if (i > 0) const SizedBox(width: 12),
            Expanded(child: cards[i]),
          ],
        ],
      );
    }

    return Column(
      children: [
        for (int i = 0; i < cards.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          cards[i],
        ],
      ],
    );
  }

  Widget _buildEmptyState(int windowDays) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.event_available_outlined,
            size: 40,
            color: AppColors.inkMuted,
          ),
          const SizedBox(height: 10),
          Text(
            appTr('Không có ngày giỗ nào trong $windowDays ngày tới'),
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppColors.ink,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            appTr(
              'Thử mở rộng khoảng thời gian tra cứu để xem các ngày giỗ Âm lịch tiếp theo của dòng họ.',
            ),
            style: TextStyle(fontSize: 13, color: AppColors.inkSecondary),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _SummaryKpiCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color accentColor;

  const _SummaryKpiCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accentColor.withAlpha(24),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: accentColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontFamily: AppTypography.monoFamily,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: accentColor,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AnniversaryCard extends StatelessWidget {
  final DeathAnniversaryDto item;
  final bool canCreateEvent;
  final bool isExpanded;
  final bool isLoadingReminders;
  final List<DeathAnniversaryReminderDto>? reminders;
  final VoidCallback onToggleReminders;
  final VoidCallback onCreateEvent;

  const _AnniversaryCard({
    required this.item,
    required this.canCreateEvent,
    required this.isExpanded,
    required this.isLoadingReminders,
    required this.reminders,
    required this.onToggleReminders,
    required this.onCreateEvent,
  });

  @override
  Widget build(BuildContext context) {
    final solarFormatted = item.anniversaryDate != null
        ? DateFormat('dd/MM/yyyy').format(item.anniversaryDate!)
        : '--/--/----';
    final remainingLabel = item.daysRemaining == 0
        ? appTr('Hôm nay')
        : appTr('Còn ${item.daysRemaining} ngày');
    final isUrgent = item.daysRemaining <= 3;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isUrgent ? AppColors.primary.withAlpha(110) : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.start,
            spacing: 12,
            runSpacing: 8,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.memberFullName,
                    style: const TextStyle(
                      fontFamily: AppTypography.serif,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      if (item.generation != null)
                        _MetaTag(
                          icon: Icons.account_tree_outlined,
                          label: appTr('Đời thứ ${item.generation}'),
                        ),
                      if (item.branchName != null &&
                          item.branchName!.isNotEmpty)
                        _MetaTag(
                          icon: Icons.lan_outlined,
                          label: item.branchName!,
                        ),
                    ],
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _BadgePill(
                    label: remainingLabel,
                    bgColor: isUrgent
                        ? AppColors.primarySoft
                        : AppColors.surfaceSubtle,
                    textColor: isUrgent
                        ? AppColors.primary
                        : AppColors.inkSecondary,
                  ),
                  if (item.milestoneDays != null)
                    _BadgePill(
                      label: appTr('Mốc ${item.milestoneDays} ngày'),
                      bgColor: const Color(0xFFFFF3E0),
                      textColor: const Color(0xFF8C5312),
                    ),
                  _BadgePill(
                    label: item.isReminded
                        ? appTr('Đã nhắc')
                        : appTr('Chờ mốc nhắc'),
                    bgColor: item.isReminded
                        ? AppColors.emeraldSoft
                        : AppColors.surfaceSubtle,
                    textColor: item.isReminded
                        ? AppColors.emerald
                        : AppColors.inkMuted,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Wrap(
              spacing: 20,
              runSpacing: 6,
              children: [
                Text(
                  appTr('Ngày giỗ Âm lịch: ${item.deathDateLunar ?? '--'}'),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                Text(
                  appTr('Ngày Dương lịch năm nay: $solarFormatted'),
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.end,
            children: [
              OutlinedButton.icon(
                key: Key('load_reminders_${item.memberId}'),
                onPressed: onToggleReminders,
                icon: Icon(
                  isExpanded
                      ? Icons.expand_less_rounded
                      : Icons.history_rounded,
                  size: 17,
                ),
                label: Text(appTr('Lịch sử nhắc giỗ')),
              ),
              if (canCreateEvent)
                ElevatedButton.icon(
                  key: Key('create_anniversary_event_${item.memberId}'),
                  onPressed: onCreateEvent,
                  icon: const Icon(Icons.celebration_outlined, size: 17),
                  label: Text(appTr('Tạo sự kiện Đám giỗ')),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                ),
            ],
          ),
          if (isExpanded) ...[
            const SizedBox(height: 12),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 10),
            if (isLoadingReminders)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: LinearProgressIndicator(),
              )
            else if (reminders == null || reminders!.isEmpty)
              Text(
                appTr('Chưa có lịch sử gửi nhắc giỗ cho thành viên này.'),
                style: TextStyle(fontSize: 12.5, color: AppColors.inkMuted),
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final r in reminders!)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.notifications_none_rounded,
                            size: 16,
                            color: AppColors.emerald,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              appTr(
                                'Mốc ${r.milestoneDays} ngày • Ngày gửi: ${r.triggerDate != null ? DateFormat('dd/MM/yyyy').format(r.triggerDate!) : '--'} • ${r.recipientCount} người nhận',
                              ),
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.inkSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
          ],
        ],
      ),
    );
  }
}

class _MetaTag extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MetaTag({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.inkMuted),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 12.5, color: AppColors.inkSecondary),
        ),
      ],
    );
  }
}

class _BadgePill extends StatelessWidget {
  final String label;
  final Color bgColor;
  final Color textColor;

  const _BadgePill({
    required this.label,
    required this.bgColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}
