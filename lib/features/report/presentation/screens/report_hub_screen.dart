import 'report_scaffold.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/security/rbac_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/heritage_card.dart';
import '../../../../core/widgets/heritage_shell_scope.dart';
import '../../../event/data/models/event_models.dart';
import '../models/report_catalog.dart';
import '../providers/report_integration_providers.dart';

import '../../../../core/l10n/app_translator.dart';

class ReportHubScreen extends ConsumerWidget {
  const ReportHubScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(dualRbacSessionProvider);
    final permissions = ref.watch(reportPermissionsProvider);
    final events = permissions.asData?.value ?? const <EventModel>[];
    return ReportScaffold(
      hub: true,
      title: Text(appTr('Báo cáo dòng họ')),
      actions: [
        IconButton(
          tooltip: appTr('Làm mới danh sách báo cáo'),
          onPressed: () {
            ref.invalidate(reportEventsProvider);
            ref.invalidate(reportPermissionsProvider);
          },
          icon: const Icon(Icons.refresh),
        ),
      ],
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(appTr('Chọn báo cáo bạn muốn xem.')),
                permissions.when(
                  data: (list) => list.isEmpty
                      ? Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Text(
                            appTr(
                              'Chưa có sự kiện. Bạn vẫn có thể xem các báo cáo gia phả và quỹ mà mình có quyền truy cập.',
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: LinearProgressIndicator(),
                  ),
                  error: (_, _) => ReportIntegrationError(
                    onRetry: () {
                      ref.invalidate(reportEventsProvider);
                      ref.invalidate(reportPermissionsProvider);
                    },
                  ),
                ),
                const SizedBox(height: 16),
                LayoutBuilder(
                  builder: (context, box) {
                    final width = box.maxWidth >= 840
                        ? (box.maxWidth - 16) / 2
                        : box.maxWidth;
                    return Wrap(
                      spacing: 16,
                      runSpacing: 16,
                      children: [
                        for (final report in reportCatalog)
                          SizedBox(
                            width: width,
                            child: HeritageCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Icon(
                                        report.icon,
                                        color: AppColors.primary,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          report.title,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Text(report.criteria),
                                  const SizedBox(height: 8),
                                  Text(report.access),
                                  const SizedBox(height: 12),
                                  OutlinedButton.icon(
                                    key: ValueKey('open_${report.us}'),
                                    onPressed: report.canOpen(session, events)
                                        ? () => context.go(report.route)
                                        : null,
                                    icon: Icon(
                                      report.canOpen(session, events)
                                          ? Icons.arrow_forward
                                          : Icons.lock_outline,
                                    ),
                                    label: Text(
                                      report.canOpen(session, events)
                                          ? appTr('Xem báo cáo')
                                          : report.needsEventPermissions(
                                                  session,
                                                ) &&
                                                !permissions.hasValue
                                          ? appTr(
                                              'Chưa kiểm tra được quyền xem',
                                            )
                                          : appTr('Chưa có quyền truy cập'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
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
  }
}

class ReportIntegrationError extends StatelessWidget {
  final VoidCallback onRetry;
  const ReportIntegrationError({super.key, required this.onRetry});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          appTr(
            'Không tải được danh sách sự kiện để kiểm tra quyền xem báo cáo.',
          ),
        ),
        TextButton(onPressed: onRetry, child: Text(appTr('Thử lại'))),
      ],
    ),
  );
}

class ReportEntryGuard extends ConsumerWidget {
  final String us;
  final Widget child;
  const ReportEntryGuard({super.key, required this.us, required this.child});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final report = reportCatalog.firstWhere((r) => r.us == us);
    final session = ref.watch(dualRbacSessionProvider);
    if (!report.needsEventPermissions(session)) {
      return report.canOpen(session, const [])
          ? child
          : _denied(context, report);
    }
    return ref
        .watch(reportPermissionsProvider)
        .when(
          loading: () =>
              const Scaffold(body: Center(child: CircularProgressIndicator())),
          error: (_, _) => Scaffold(
            body: Center(
              child: ReportIntegrationError(
                onRetry: () {
                  ref.invalidate(reportEventsProvider);
                  ref.invalidate(reportPermissionsProvider);
                },
              ),
            ),
          ),
          data: (events) => report.canOpen(session, events)
              ? child
              : _denied(context, report),
        );
  }

  Widget _denied(BuildContext context, ReportDefinition report) => Scaffold(
    appBar: HeritageShellScope.appBarOrNull(
      context,
      AppBar(title: Text(report.title)),
    ),
    body: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(appTr('Bạn chưa có quyền truy cập báo cáo này.')),
          Text(report.access),
          TextButton(
            onPressed: () => context.go('/reports'),
            child: Text(appTr('Về trang Báo cáo')),
          ),
        ],
      ),
    ),
  );
}
