import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/security/rbac_models.dart';

import '../../../../core/l10n/app_translator.dart';

/// Màn hình Xác thực, Kích hoạt hồ sơ ảo (`PositionLinkCode`) & Cấu hình Dual-RBAC.
class AuthScreen extends ConsumerWidget {
  const AuthScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(dualRbacSessionProvider);

    return Scaffold(
      appBar: AppBar(title: Text(appTr('Quản lý tài khoản & phân quyền'))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 780),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          appTr('Hồ sơ & Tài khoản hiện tại'),
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Text(appTr('Họ tên: ${session.fullName}')),
                        Text(
                          appTr('Mã thành viên (MEMBER): ${session.memberId}'),
                        ),
                        Text(
                          appTr(
                            'Mã tài khoản (USER_ACCOUNT): ${session.accountId}',
                          ),
                        ),
                        Text(appTr('Chi nhánh: ${session.branchName}')),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          appTr('1. Phân quyền vai trò chính trong dòng họ'),
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: session.globalRoles.map((role) {
                            return Chip(
                              label: Text('${role.displayName} (${role.code})'),
                              avatar: const Icon(Icons.check_circle_outline),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          appTr(
                            '2. Phân quyền Động Theo Sự kiện (EVENT_PERSONNEL)',
                          ),
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        ...session.eventRolesByEventId.values
                            .expand((ctxs) => ctxs)
                            .map(
                              (ctx) => ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(Icons.event_available),
                                title: Text(
                                  appTr(
                                    'Sự kiện: ${ctx.eventId} • ${ctx.role.displayName}',
                                  ),
                                ),
                                subtitle: Text(
                                  appTr(
                                        'Trạng thái: ${ctx.eventStatus.displayName} | ',
                                      ) +
                                      appTr(
                                        'Chế độ chỉ đọc (is_read_only): ${ctx.isEffectiveReadOnly ? "BẬT" : "TẮT"}',
                                      ),
                                ),
                              ),
                            ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
