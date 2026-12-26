import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/adaptive_modal.dart';
import '../../../event/data/models/event_models.dart';
import '../../../event/presentation/providers/event_providers.dart';
import '../../data/models/role_models.dart';
import '../providers/role_providers.dart';
import 'assign_role_bottom_sheet.dart';
import 'revoke_role_dialog.dart';
import '../../../../core/theme/app_theme.dart';

import '../../../../core/l10n/app_translator.dart';

class EventRolesTab extends ConsumerWidget {
  const EventRolesTab({super.key});

  void _openAssign(
    BuildContext context,
    String eventId,
    AssignableRoleCode role,
  ) {
    showAdaptiveSheetOrDialog(
      context: context,
      maxDesktopWidth: 600,
      builder: (_) => AssignRoleBottomSheet(
        initialScope: RoleScopeType.event,
        initialTargetId: eventId,
        initialRole: role,
      ),
    );
  }

  void _openRevoke(
    BuildContext context,
    EventPersonnelModel personnel,
    EventModel event,
  ) {
    final roleEnum = AssignableRoleCode.fromCode(personnel.eventRole);
    showDialog(
      context: context,
      builder: (_) => RevokeRoleDialog(
        memberId: personnel.memberId,
        memberName: personnel.memberName ?? appTr('Thành viên'),
        roleCode: roleEnum.code,
        roleDisplayName: roleEnum.displayName,
        scopeType: RoleScopeType.event,
        scopeId: event.eventId,
        scopeName: event.eventName,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventState = ref.watch(eventListProvider);
    final roleState = ref.watch(roleManagementProvider);
    final events = eventState.events;

    if (events.isEmpty) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text(
            appTr('Chưa có sự kiện nào trong hệ thống.'),
            style: TextStyle(fontSize: 13, color: AppColors.inkMuted),
          ),
        ),
      );
    }

    final selectedEventId = roleState.selectedEventId ?? events.first.eventId;
    final currentEvent = events.firstWhere(
      (e) => e.eventId == selectedEventId,
      orElse: () => events.first,
    );

    final headOfOrg = currentEvent.headOfOrganizer;
    final treasurer = currentEvent.eventTreasurer;
    final otherMembers = currentEvent.personnel
        .where(
          (p) =>
              p.eventRole != 'HeadOfOrganizer' &&
              p.eventRole != 'EventTreasurer',
        )
        .toList();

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
              // Event Picker Selector Card
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.surfaceSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appTr('CHỌN SỰ KIỆN PHÂN BỔ NHÂN SỰ:'),
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                        color: AppColors.goldText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
                      borderRadius: AppTheme.dropdownBorderRadius,
                      dropdownColor: AppColors.surface,
                      icon: AppTheme.dropdownIcon,
                      initialValue: selectedEventId,
                      isExpanded: true,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.ink,
                      ),
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        filled: true,
                        fillColor: AppColors.surfaceSubtle,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                      ),
                      items: events
                          .map(
                            (e) => DropdownMenuItem(
                              value: e.eventId,
                              child: Text(
                                appTr(
                                  '${e.eventName} (${e.eventDateLunar ?? "Sắp tới"})',
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          ref
                              .read(roleManagementProvider.notifier)
                              .selectEvent(val);
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              if (currentEvent.isClosed) ...[
                Container(
                  key: const Key('event_roles_closed_banner'),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.borderStrong),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.lock_outline,
                        size: 16,
                        color: AppColors.inkSecondary,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          appTr(
                            'Sự kiện đã khóa sổ — danh sách nhân sự Ban Tổ Chức đang ở chế độ Chỉ đọc (không thể gán hoặc thu hồi).',
                          ),
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.inkSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // 1. Trưởng Ban Tổ Chức (HeadOfOrganizer)
              _buildSectionCard(
                context: context,
                title: appTr('Trưởng Ban Tổ Chức (Head)'),
                icon: Icons.gavel,
                iconColor: AppColors.primary,
                actionWidget: (!currentEvent.isClosed && headOfOrg == null)
                    ? TextButton.icon(
                        onPressed: () => _openAssign(
                          context,
                          currentEvent.eventId,
                          AssignableRoleCode.headOfOrganizer,
                        ),
                        icon: const Icon(Icons.add, size: 14),
                        label: Text(appTr('Bổ Nhiệm')),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          textStyle: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      )
                    : null,
                child: headOfOrg != null
                    ? _buildPersonnelItem(
                        context,
                        headOfOrg,
                        appTr(
                          'Toàn quyền điều phối đại lễ & phê duyệt chi phí',
                        ),
                        AppColors.primary,
                        currentEvent.isClosed
                            ? null
                            : () =>
                                  _openRevoke(context, headOfOrg, currentEvent),
                      )
                    : Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          appTr(
                            'Chưa chỉ định Trưởng Ban Tổ Chức cho sự kiện này.',
                          ),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontStyle: FontStyle.italic,
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ),
              ),
              const SizedBox(height: 10),

              // 2. Thủ Quỹ Sự Kiện (EventTreasurer)
              _buildSectionCard(
                context: context,
                title: appTr('Thủ Quỹ Sự Kiện (Treasurer)'),
                icon: Icons.account_balance_wallet_outlined,
                iconColor: AppColors.goldText,
                actionWidget: currentEvent.isClosed
                    ? null
                    : TextButton.icon(
                        onPressed: () => _openAssign(
                          context,
                          currentEvent.eventId,
                          AssignableRoleCode.eventTreasurer,
                        ),
                        icon: const Icon(Icons.add, size: 14),
                        label: Text(appTr('Thêm Thủ Quỹ')),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          textStyle: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                child: treasurer != null
                    ? _buildPersonnelItem(
                        context,
                        treasurer,
                        appTr(
                          'Thu đóng góp, ghi sổ công đức, chi trả tổ chức sự kiện',
                        ),
                        AppColors.goldText,
                        currentEvent.isClosed
                            ? null
                            : () =>
                                  _openRevoke(context, treasurer, currentEvent),
                      )
                    : Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          appTr('Chưa chỉ định Thủ Quỹ cho sự kiện này.'),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontStyle: FontStyle.italic,
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ),
              ),
              const SizedBox(height: 10),

              // 3. Thành Viên Ban Tổ Chức (OrganizerMember)
              _buildSectionCard(
                context: context,
                title: appTr('Thành Viên Ban Tổ Chức'),
                icon: Icons.group_outlined,
                iconColor: AppColors.primary,
                actionWidget: currentEvent.isClosed
                    ? null
                    : TextButton.icon(
                        onPressed: () => _openAssign(
                          context,
                          currentEvent.eventId,
                          AssignableRoleCode.organizerMember,
                        ),
                        icon: const Icon(Icons.add, size: 14),
                        label: Text(appTr('Thêm Thành Viên')),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          textStyle: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                child: otherMembers.isEmpty
                    ? Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          appTr('Chưa bổ sung thành viên ban tổ chức.'),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontStyle: FontStyle.italic,
                            color: AppColors.inkMuted,
                          ),
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: otherMembers.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 6),
                        itemBuilder: (context, idx) {
                          final member = otherMembers[idx];
                          return _buildPersonnelItem(
                            context,
                            member,
                            appTr('Phụ trách điều phối & hậu cần sự kiện'),
                            AppColors.inkSecondary,
                            currentEvent.isClosed
                                ? null
                                : () => _openRevoke(
                                    context,
                                    member,
                                    currentEvent,
                                  ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required BuildContext context,
    required String title,
    required IconData icon,
    required Color iconColor,
    Widget? actionWidget,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.surfaceSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 18, color: iconColor),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
              ?actionWidget,
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  Widget _buildPersonnelItem(
    BuildContext context,
    EventPersonnelModel personnel,
    String dutyDescription,
    Color avatarColor,
    VoidCallback? onRevoke,
  ) {
    final name = personnel.memberName ?? appTr('Thành viên');
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: avatarColor.withAlpha(40),
            foregroundColor: avatarColor,
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : '?',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.ink,
                  ),
                ),
                Text(
                  dutyDescription,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (onRevoke != null)
            IconButton(
              tooltip: appTr('Thu hồi quyền hạn'),
              onPressed: onRevoke,
              icon: const Icon(Icons.remove_moderator, size: 16),
              color: AppColors.danger,
              style: IconButton.styleFrom(
                backgroundColor: AppColors.primarySoft,
                padding: const EdgeInsets.all(6),
                minimumSize: const Size(28, 28),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            )
          else
            Tooltip(
              message: appTr('Sự kiện đã khóa sổ — Chỉ đọc'),
              child: Padding(
                padding: EdgeInsets.all(6),
                child: Icon(
                  Icons.lock_outline,
                  size: 16,
                  color: AppColors.inkMuted,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
