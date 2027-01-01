import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/security/rbac_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../data/models/event_models.dart';

import '../../../../core/l10n/app_translator.dart';

class EventCard extends StatelessWidget {
  final EventModel event;
  final VoidCallback onTap;
  final VoidCallback onAssignPersonnel;
  final VoidCallback onChangeStatus;
  final bool canAssignPersonnel;
  final bool canChangeStatus;
  final bool canCloseEvent;

  const EventCard({
    super.key,
    required this.event,
    required this.onTap,
    required this.onAssignPersonnel,
    required this.onChangeStatus,
    this.canAssignPersonnel = true,
    this.canChangeStatus = true,
    this.canCloseEvent = false,
  });

  @override
  Widget build(BuildContext context) {
    final ended = event.lifecycleStatus == EventLifecycleStatus.ended;
    final isClosed = event.isClosed || ended;
    final isRegistrationOpen = event.status == 'RegistrationOpen';
    final isRegistrationExpired =
        isRegistrationOpen &&
        event.registrationDeadline != null &&
        DateTime.now().isAfter(event.registrationDeadline!);
    final accentColor = isClosed
        ? AppColors.borderStrong
        : (isRegistrationOpen ? AppColors.primary : AppColors.gold);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: isClosed ? AppColors.borderStrong : AppColors.border,
          width: 1,
        ),
        boxShadow: AppShadows.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: accentColor, width: 3)),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Header Card: Tags & Dual Calendar Box
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Cột thông tin tên & huy hiệu
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                _buildCategoryTag(),
                                _buildStatusBadge(
                                  isRegistrationOpen,
                                  isClosed,
                                  isRegistrationExpired,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              event.eventName,
                              style: TextStyle(
                                fontFamily: AppTypography.serif,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: isClosed
                                    ? AppColors.inkSecondary
                                    : AppColors.ink,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),

                      // Hộp Lịch Kép Âm - Dương
                      _buildDualCalendarBox(isClosed),
                    ],
                  ),
                ),

                const Divider(height: 1, color: AppColors.border),

                // 2. Body Card: Location, Metrics, Personnel & Progress
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Location
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 16,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              event.location,
                              style: const TextStyle(
                                fontFamily: AppTypography.sans,
                                fontSize: 12.5,
                                color: AppColors.inkSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      // Metrics Strip (3 ô số liệu)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 8,
                          horizontal: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceSubtle,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            _buildMetricColumn(
                              'Tham Gia',
                              event.registeredHouseholds > 0
                                  ? appTr('${event.registeredHouseholds} Hộ')
                                  : ((isRegistrationOpen &&
                                            !isRegistrationExpired)
                                        ? appTr('Đang mở')
                                        : '—'),
                            ),
                            _buildVerticalDivider(),
                            _buildMetricColumn(
                              appTr('Quy Mô'),
                              event.banquetTables > 0
                                  ? appTr('${event.banquetTables} Mâm')
                                  : (event.maxCapacity != null &&
                                            event.maxCapacity! > 0
                                        ? appTr('${event.maxCapacity} Khách')
                                        : '—'),
                            ),
                            _buildVerticalDivider(),
                            _buildMetricColumn(
                              appTr('Dự Toán'),
                              event.formattedBudgetMillion,
                              isHighlight: true,
                            ),
                          ],
                        ),
                      ),

                      // Key Personnel (Trưởng BTC & Thủ Quỹ)
                      if (event.personnel.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            if (event.headOfOrganizer != null) ...[
                              const Icon(
                                Icons.person_pin_circle_outlined,
                                size: 14,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  'BTC: ${event.headOfOrganizer!.memberName ?? event.headOfOrganizer!.memberId}',
                                  style: const TextStyle(
                                    fontFamily: AppTypography.sans,
                                    fontSize: 11.5,
                                    color: AppColors.inkSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                            if (event.eventTreasurer != null) ...[
                              const SizedBox(width: 8),
                              const Icon(
                                Icons.account_balance_wallet_outlined,
                                size: 14,
                                color: AppColors.tealLedger,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  appTr(
                                    'Thủ quỹ: ${event.eventTreasurer!.memberName ?? event.eventTreasurer!.memberId}',
                                  ),
                                  style: const TextStyle(
                                    fontFamily: AppTypography.sans,
                                    fontSize: 11.5,
                                    color: AppColors.inkSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],

                      // Preparation Progress Bar
                      if (event.totalTasks > 0 && !isClosed) ...[
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                appTr('Tiến độ chuẩn bị hậu cần'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: AppTypography.sans,
                                  fontSize: 11,
                                  color: AppColors.inkMuted,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              appTr(
                                '${event.completedTasks}/${event.totalTasks} việc (${(event.taskProgress * 100).toInt()}%)',
                              ),
                              style: AppTypography.mono(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: event.taskProgress,
                            backgroundColor: AppColors.border,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              AppColors.primary,
                            ),
                            minHeight: 5,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                // 3. Footer Action Buttons
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: const BoxDecoration(
                    color: AppColors.canvas,
                    border: Border(top: BorderSide(color: AppColors.border)),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final detailBtn = OutlinedButton(
                        onPressed: onTap,
                        style: OutlinedButton.styleFrom(
                          backgroundColor: AppColors.surface,
                          side: const BorderSide(color: AppColors.borderStrong),
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Text(
                          appTr('Chi Tiết'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          softWrap: false,
                          style: TextStyle(
                            fontFamily: AppTypography.sans,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.inkSecondary,
                          ),
                        ),
                      );

                      final quickIcons = [
                        IconButton(
                          tooltip: appTr('Báo cáo thu chi minh bạch'),
                          onPressed: () => context.push(
                            '/events/${event.eventId}/transparency-report',
                          ),
                          icon: const Icon(Icons.summarize_outlined, size: 17),
                          color: AppColors.emerald,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints.tightFor(
                            width: 34,
                            height: 34,
                          ),
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.surface,
                            side: const BorderSide(
                              color: AppColors.borderStrong,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: appTr('Bảng điều khiển ngân sách'),
                          onPressed: () =>
                              context.push('/events/${event.eventId}/budget'),
                          icon: const Icon(
                            Icons.account_balance_wallet_outlined,
                            size: 17,
                          ),
                          color: AppColors.primary,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints.tightFor(
                            width: 34,
                            height: 34,
                          ),
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.surface,
                            side: const BorderSide(
                              color: AppColors.borderStrong,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: appTr('Công việc chuẩn bị'),
                          onPressed: () =>
                              context.push('/events/${event.eventId}/tasks'),
                          icon: const Icon(Icons.assignment_outlined, size: 17),
                          color: AppColors.inkSecondary,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints.tightFor(
                            width: 34,
                            height: 34,
                          ),
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.surface,
                            side: const BorderSide(
                              color: AppColors.borderStrong,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                        if (canAssignPersonnel && !event.isClosed)
                          IconButton(
                            tooltip: appTr('Chỉ định nhân sự BTC'),
                            onPressed: onAssignPersonnel,
                            icon: const Icon(Icons.group_outlined, size: 17),
                            color: AppColors.inkSecondary,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints.tightFor(
                              width: 34,
                              height: 34,
                            ),
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.surface,
                              side: const BorderSide(
                                color: AppColors.borderStrong,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                      ];

                      final showAction = ended
                          ? canCloseEvent
                          : canChangeStatus && !event.isClosed;
                      final statusBtn = showAction
                          ? ElevatedButton(
                              onPressed: ended
                                  ? () => context.push(
                                      '/events/${event.eventId}/lock',
                                    )
                                  : onChangeStatus,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 9,
                                ),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: Text(
                                ended
                                    ? appTr('Khóa sổ')
                                    : appTr('Chuyển Bước →'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                softWrap: false,
                                style: const TextStyle(
                                  fontFamily: AppTypography.sans,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            )
                          : null;

                      if (constraints.maxWidth >= 430) {
                        return Row(
                          children: [
                            Expanded(child: detailBtn),
                            for (final iconBtn in quickIcons) ...[
                              const SizedBox(width: 6),
                              iconBtn,
                            ],
                            if (statusBtn != null) ...[
                              const SizedBox(width: 8),
                              Expanded(child: statusBtn),
                            ],
                          ],
                        );
                      }

                      // Mobile (< 430px): chia 2 tầng gọn gàng để không rớt chữ
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              for (int i = 0; i < quickIcons.length; i++) ...[
                                if (i > 0) const SizedBox(width: 6),
                                Expanded(child: quickIcons[i]),
                              ],
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(child: detailBtn),
                              if (statusBtn != null) ...[
                                const SizedBox(width: 8),
                                Expanded(child: statusBtn),
                              ],
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryTag() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.primary.withAlpha(65)),
      ),
      child: Text(
        appTr('Sự kiện lớn'),
        style: TextStyle(
          fontFamily: AppTypography.sans,
          fontSize: 9.5,
          fontWeight: FontWeight.bold,
          color: AppColors.primary,
        ),
      ),
    );
  }

  Widget _buildStatusBadge(
    bool isOpen,
    bool isClosed,
    bool isRegistrationExpired,
  ) {
    Color bg = AppColors.emeraldSoft;
    Color text = AppColors.emerald;
    Color? borderColor;
    String label = event.lifecycleStatus.displayName;

    if (isRegistrationExpired) {
      bg = AppColors.dangerSoft;
      text = AppColors.danger;
      borderColor = AppColors.danger.withAlpha(80);
      label = appTr('Hết hạn đăng ký');
    } else if (isOpen) {
      bg = AppColors.emeraldSoft;
      text = AppColors.emerald;
      label = appTr('Đang mở đăng ký');
    } else if (event.status == 'Ongoing') {
      bg = AppColors.goldSoft;
      text = AppColors.goldText;
      borderColor = AppColors.gold.withAlpha(90);
      label = appTr('Đang Diễn Ra');
    } else if (event.status == 'Ended') {
      bg = AppColors.amberSoft;
      text = AppColors.amber;
      borderColor = AppColors.amber.withAlpha(80);
      label = appTr('Đã kết thúc');
    } else if (event.status == 'Closed' || isClosed) {
      bg = AppColors.surfaceSubtle;
      text = AppColors.inkMuted;
      label = appTr('Đã Khóa Sổ');
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: borderColor != null ? Border.all(color: borderColor) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isOpen && !isRegistrationExpired) ...[
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(color: text, shape: BoxShape.circle),
            ),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: AppTypography.sans,
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                color: text,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDualCalendarBox(bool isClosed) {
    final lunar = event.eventDateLunar?.replaceAll('Âm Lịch', '').trim();
    return Container(
      width: 74,
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      decoration: BoxDecoration(
        color: isClosed ? AppColors.surfaceSubtle : AppColors.goldSoft,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: isClosed ? AppColors.border : AppColors.gold.withAlpha(110),
        ),
      ),
      child: Column(
        children: [
          Text(
            lunar == null || lunar.isEmpty ? '—' : lunar,
            style: AppTypography.mono(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: isClosed ? AppColors.inkMuted : AppColors.primary,
            ),
          ),
          Text(
            appTr('ÂM LỊCH'),
            style: TextStyle(
              fontFamily: AppTypography.sans,
              fontSize: 8,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
              color: isClosed ? AppColors.inkMuted : AppColors.goldText,
            ),
          ),
          const SizedBox(height: 3),
          Container(
            padding: const EdgeInsets.only(top: 3),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: isClosed
                      ? AppColors.border
                      : AppColors.gold.withAlpha(90),
                  width: 0.8,
                ),
              ),
            ),
            child: Text(
              '${event.formattedSolarDayMonth} DL',
              style: const TextStyle(
                fontFamily: AppTypography.sans,
                fontSize: 9,
                fontWeight: FontWeight.w500,
                color: AppColors.inkSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricColumn(
    String label,
    String value, {
    bool isHighlight = false,
  }) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: AppTypography.sans,
              fontSize: 9.5,
              color: AppColors.inkMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: AppTypography.mono(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: isHighlight ? AppColors.primary : AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVerticalDivider() {
    return Container(height: 24, width: 1, color: AppColors.border);
  }
}
