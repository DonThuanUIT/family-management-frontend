import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/security/rbac_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/adaptive_modal.dart';
import '../../data/models/event_models.dart';
import 'assign_personnel_dialog.dart';
import 'edit_event_sheet.dart';
import 'event_notifications_dialog.dart';
import 'event_registration_section.dart';

import '../../../../core/l10n/app_translator.dart';

class EventDetailDialog extends ConsumerWidget {
  final EventModel event;

  const EventDetailDialog({super.key, required this.event});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(dualRbacSessionProvider);
    final canManageTasks = session.canManageTasks(
      isClosed: event.isClosed,
      personnel: event.personnel,
      eventId: event.eventId,
    );
    final canViewLogistics = session.canViewEventLogistics(
      personnel: event.personnel,
      eventId: event.eventId,
    );
    final canOperateEvent =
        !event.isClosed &&
        session.canOperateEvent(
          personnel: event.personnel,
          eventId: event.eventId,
        );
    final secondaryActionStyle = OutlinedButton.styleFrom(
      backgroundColor: AppColors.surfaceSubtle,
      foregroundColor: AppColors.ink,
      side: const BorderSide(color: AppColors.borderStrong),
      padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
    );

    return Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Container(
        padding: const EdgeInsets.all(20),
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 620),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: const Icon(
                      Icons.celebration,
                      color: AppColors.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          event.eventName,
                          style: const TextStyle(
                            fontFamily: AppTypography.serif,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          appTr(
                            'Mã sự kiện: ${event.eventId} • Trạng thái: ${event.lifecycleStatus.displayName}',
                          ),
                          style: const TextStyle(
                            fontFamily: AppTypography.sans,
                            fontSize: 11,
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.close,
                      size: 20,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                ],
              ),
              const Divider(height: 24, color: AppColors.border),

              // Thông tin lịch trình
              _infoRow(
                appTr('Lịch Dương:'),
                '${event.formattedSolarTime} - ${event.formattedSolarDate}',
              ),
              _infoRow(
                appTr('Lịch Âm:'),
                event.eventDateLunar ?? appTr('Chưa ghi nhận'),
              ),
              _infoRow(appTr('Địa điểm:'), event.location),
              _infoRow(
                appTr('Dự toán ngân sách:'),
                '${event.estimatedBudget.toStringAsFixed(0)} VND (${event.formattedBudgetMillion})',
                useMono: true,
              ),
              if (event.description != null && event.description!.isNotEmpty)
                _infoRow(appTr('Ghi chú / Kế hoạch:'), event.description!),

              const Divider(height: 24, color: AppColors.border),

              // Ban Tổ Chức & Thủ Quỹ
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      appTr('Ban Tổ Chức & Thủ Quỹ'),
                      style: TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  if (event.isClosed) ...[
                    const SizedBox(width: 8),
                    Container(
                      key: const Key('event_detail_closed_readonly_badge'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.borderStrong),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.lock_outline,
                            size: 12,
                            color: AppColors.inkSecondary,
                          ),
                          SizedBox(width: 4),
                          Text(
                            appTr('Đã khóa sổ • Chỉ đọc'),
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else if (session.canManageEventLifecycleAndPersonnel) ...[
                    const SizedBox(width: 8),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        showDialog(
                          context: context,
                          builder: (_) => AssignPersonnelDialog(event: event),
                        );
                      },
                      icon: const Icon(Icons.person_add_alt_1, size: 14),
                      label: Text(
                        appTr('Phân công'),
                        style: TextStyle(fontSize: 11.5),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),

              if (event.personnel.isEmpty)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    appTr('Chưa có nhân sự nào được chỉ định cho sự kiện này.'),
                    style: TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 12,
                      color: AppColors.inkMuted,
                    ),
                  ),
                )
              else
                ...event.personnel.map(
                  (p) => Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.memberName ?? p.memberId,
                                style: const TextStyle(
                                  fontFamily: AppTypography.sans,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.ink,
                                ),
                              ),
                              Text(
                                appTr('Mã thành viên: ${p.memberId}'),
                                style: const TextStyle(
                                  fontFamily: AppTypography.sans,
                                  fontSize: 10.5,
                                  color: AppColors.inkMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.goldSoft,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: AppColors.gold.withAlpha(90),
                            ),
                          ),
                          child: Text(
                            p.roleDisplayName,
                            style: const TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                              color: AppColors.goldText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              const SizedBox(height: 14),

              // Khu vực đăng ký tham dự của hộ gia đình (US-41)
              EventRegistrationSection(event: event),

              const SizedBox(height: 14),

              // Nút xem danh sách công việc chuẩn bị (US-07)
              ElevatedButton.icon(
                onPressed: () {
                  final router = GoRouter.of(context);
                  Navigator.of(context, rootNavigator: true).pop();
                  router.push('/events/${event.eventId}/tasks');
                },
                icon: const Icon(Icons.assignment_outlined, size: 16),
                label: Text(
                  canManageTasks
                      ? appTr('Xem & Phân Công Công Việc')
                      : appTr('Xem Công Việc Chuẩn Bị'),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // Nút mở Dashboard Hậu Cần Sự Kiện cho BTC
              if (canViewLogistics) ...[
                ElevatedButton.icon(
                  onPressed: () {
                    final router = GoRouter.of(context);
                    Navigator.of(context, rootNavigator: true).pop();
                    router.push('/events/${event.eventId}/logistics');
                  },
                  icon: const Icon(Icons.analytics_outlined, size: 16),
                  label: Text(appTr('Tổng quan hậu cần & chia cỗ')),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.emerald,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],

              // Nút mở Bảng Điều Khiển Ngân Sách Sự Kiện
              OutlinedButton.icon(
                onPressed: () {
                  final router = GoRouter.of(context);
                  Navigator.of(context, rootNavigator: true).pop();
                  router.push('/events/${event.eventId}/budget');
                },
                icon: const Icon(
                  Icons.account_balance_wallet_outlined,
                  size: 16,
                  color: AppColors.primary,
                ),
                label: Text(
                  appTr('Bảng Điều Khiển Ngân Sách'),
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                style: secondaryActionStyle,
              ),
              const SizedBox(height: 8),

              // Nút mở Báo Cáo Thu Chi Minh Bạch Sau Sự Kiện (Read-Only)
              OutlinedButton.icon(
                onPressed: () {
                  final router = GoRouter.of(context);
                  Navigator.of(context, rootNavigator: true).pop();
                  router.push('/events/${event.eventId}/transparency-report');
                },
                icon: const Icon(
                  Icons.summarize_outlined,
                  size: 16,
                  color: AppColors.tealLedger,
                ),
                label: Text(
                  appTr('Báo cáo thu chi minh bạch'),
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                style: secondaryActionStyle,
              ),
              const SizedBox(height: 8),

              // Nút mở Báo cáo Danh sách Đóng góp / Bảng kê công đức (Trưởng tộc / Trưởng chi / Admin)
              if (session.canViewContributionsListReport) ...[
                OutlinedButton.icon(
                  onPressed: () {
                    final router = GoRouter.of(context);
                    Navigator.of(context, rootNavigator: true).pop();
                    router.push(
                      '/events/${event.eventId}/contributions-report',
                    );
                  },
                  icon: const Icon(
                    Icons.auto_stories_outlined,
                    size: 16,
                    color: AppColors.goldText,
                  ),
                  label: Text(
                    appTr('Bảng Kê Công Đức Sự Kiện'),
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  style: secondaryActionStyle,
                ),
                const SizedBox(height: 8),
              ],

              // Nút mở Báo cáo Chứng từ Tài chính Sự kiện (US-70)
              if (session.canViewFinancialVouchersReport) ...[
                OutlinedButton.icon(
                  onPressed: () {
                    final router = GoRouter.of(context);
                    Navigator.of(context, rootNavigator: true).pop();
                    router.push('/events/${event.eventId}/financial-vouchers');
                  },
                  icon: const Icon(
                    Icons.receipt_long_outlined,
                    size: 16,
                    color: AppColors.inkSecondary,
                  ),
                  label: Text(
                    appTr('Chứng từ tài chính sự kiện'),
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  style: secondaryActionStyle,
                ),
                const SizedBox(height: 8),
              ],

              const SizedBox(height: 2),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        showDialog(
                          context: context,
                          builder: (_) =>
                              EventNotificationsDialog(eventId: event.eventId),
                        );
                      },
                      icon: const Icon(
                        Icons.notifications_active_outlined,
                        size: 16,
                      ),
                      label: Text(
                        appTr('Thông Báo'),
                        style: TextStyle(fontSize: 11.5),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.inkSecondary,
                        side: const BorderSide(color: AppColors.borderStrong),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
                  if (canOperateEvent) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          showAdaptiveSheetOrDialog(
                            context: context,
                            maxDesktopWidth: 680,
                            builder: (_) => EditEventSheet(event: event),
                          );
                        },
                        icon: const Icon(Icons.edit_calendar, size: 16),
                        label: Text(
                          appTr('Đổi Lịch Trình'),
                          style: TextStyle(fontSize: 11.5),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value, {bool useMono = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 104,
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: AppTypography.sans,
                fontSize: 12,
                color: AppColors.inkMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: useMono
                  ? AppTypography.mono(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    )
                  : const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
