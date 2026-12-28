import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/adaptive_modal.dart';
import '../../data/models/role_models.dart';
import '../providers/role_providers.dart';

import '../../../../core/l10n/app_translator.dart';

class AuditLogTab extends ConsumerWidget {
  const AuditLogTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roleState = ref.watch(roleManagementProvider);
    final logs = roleState.auditLogs;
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
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Icon(
                          Icons.history,
                          size: 16,
                          color: AppColors.goldText,
                        ),
                        SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            appTr('LỊCH SỬ PHÂN QUYỀN'),
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                              color: AppColors.goldText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: AppColors.emerald,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        appTr('Thời gian thực'),
                        style: TextStyle(
                          fontSize: 10,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),

              if (roleState.isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                )
              else if (logs.isEmpty)
                Container(
                  padding: const EdgeInsets.all(32),
                  alignment: Alignment.center,
                  child: Text(
                    appTr(
                      'Chưa có lượt thao tác nào được ghi nhận vào lịch sử hệ thống.',
                    ),
                    style: TextStyle(fontSize: 12, color: AppColors.inkMuted),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.surfaceSubtle),
                  ),
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: logs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      final log = logs[index];
                      return _buildTimelineItem(log);
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTimelineItem(AuditLogModel log) {
    final isAssign = log.isAssign;
    final isRevoke = log.isRevoke;
    final dotColor = isAssign
        ? AppColors.emerald
        : (isRevoke ? AppColors.danger : AppColors.tealLedger);
    final actionIcon = isAssign
        ? Icons.add_moderator
        : (isRevoke ? Icons.remove_moderator : Icons.history_edu);
    final actionTitle = isAssign
        ? appTr('Chỉ Định Vai Trò')
        : (isRevoke ? appTr('Thu Hồi Vai Trò') : appTr('Thao tác khác'));

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Indicator
        Padding(
          padding: const EdgeInsets.only(top: 4, right: 10),
          child: Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [
                BoxShadow(
                  color: dotColor.withAlpha(60),
                  blurRadius: 4,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
        ),

        // Content
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Icon(actionIcon, size: 13, color: dotColor),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              actionTitle,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: dotColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      log.formattedCreatedAt,
                      style: const TextStyle(
                        fontSize: 9.5,
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),

                RichText(
                  text: TextSpan(
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.ink,
                      height: 1.35,
                    ),
                    children: isAssign || isRevoke
                        ? [
                            TextSpan(
                              text: log.actorFullName,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            TextSpan(
                              text: isAssign
                                  ? appTr(' đã chỉ định ')
                                  : appTr(' đã thu hồi vai trò '),
                            ),
                            TextSpan(
                              text: log.roleDisplayName.isNotEmpty
                                  ? log.roleDisplayName
                                  : log.roleCode,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                            TextSpan(text: appTr(' của ')),
                            TextSpan(
                              text: log.targetFullName,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (log.scopeName != null &&
                                log.scopeName!.isNotEmpty) ...[
                              TextSpan(text: appTr(' tại ')),
                              TextSpan(
                                text: log.scopeName!,
                                style: const TextStyle(
                                  fontStyle: FontStyle.italic,
                                  color: AppColors.goldText,
                                ),
                              ),
                            ],
                            const TextSpan(text: '.'),
                          ]
                        : [
                            TextSpan(
                              text: log.actorFullName,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            TextSpan(text: appTr(' đã thực hiện ')),
                            TextSpan(
                              text: log.actionType,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.tealLedger,
                              ),
                            ),
                            if (log.targetFullName.isNotEmpty) ...[
                              const TextSpan(text: ' • '),
                              TextSpan(
                                text: log.targetFullName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                            if (log.scopeName != null &&
                                log.scopeName!.isNotEmpty) ...[
                              TextSpan(text: appTr(' tại ')),
                              TextSpan(
                                text: log.scopeName!,
                                style: const TextStyle(
                                  fontStyle: FontStyle.italic,
                                  color: AppColors.goldText,
                                ),
                              ),
                            ],
                            const TextSpan(text: '.'),
                          ],
                  ),
                ),

                if (log.description != null && log.description!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      appTr('“Lý do: ${log.description!}”'),
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontStyle: FontStyle.italic,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
