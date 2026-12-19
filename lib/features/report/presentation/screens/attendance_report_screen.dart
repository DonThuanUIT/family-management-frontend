import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/heritage_shell_scope.dart';
import '../providers/report_integration_providers.dart';
import '../../../event/presentation/screens/event_logistics_dashboard_screen.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

/// US-66 reuses the authoritative US-42 query, filters and export.
class AttendanceReportScreen extends ConsumerStatefulWidget {
  final String? initialEventId;
  final SaveExportedFileCallback? onSaveFile;
  final PrintLogisticsPdfCallback? onPrintPdf;
  const AttendanceReportScreen({
    super.key,
    this.initialEventId,
    this.onSaveFile,
    this.onPrintPdf,
  });
  @override
  ConsumerState<AttendanceReportScreen> createState() =>
      _AttendanceReportScreenState();
}

class _AttendanceReportScreenState
    extends ConsumerState<AttendanceReportScreen> {
  String? _eventId;
  @override
  void initState() {
    super.initState();
    _eventId = widget.initialEventId;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(attendanceReportEventsProvider, (_, next) {
      final allowed = next.asData?.value;
      if (allowed != null && !allowed.any((e) => e.eventId == _eventId)) {
        _eventId = null;
      }
    });
    final events = ref.watch(attendanceReportEventsProvider);
    return Scaffold(
      backgroundColor: HeritageShellScope.scaffoldBackgroundColor(context),
      appBar: AppBar(title: const Text('Danh sách đăng ký tham dự')),
      body: events.when(
        skipLoadingOnRefresh: false,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Không tải được danh sách sự kiện.'),
              TextButton(
                onPressed: () => ref.invalidate(reportEventsProvider),
                child: const Text('Thử lại'),
              ),
            ],
          ),
        ),
        data: (list) {
          final selected = list.any((e) => e.eventId == _eventId)
              ? _eventId
              : null;
          return list.isEmpty
              ? const Center(
                  child: Text('Chưa có sự kiện để xem đăng ký tham dự.'),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: DropdownButtonFormField<String>(
                        menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
                        borderRadius: AppTheme.dropdownBorderRadius,
                        dropdownColor: AppColors.surface,
                        style: AppTheme.dropdownTextStyle,
                        icon: AppTheme.dropdownIcon,
                        key: const Key('attendance_event_filter'),
                        initialValue: selected,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Chọn sự kiện',
                          border: OutlineInputBorder(),
                        ),
                        items: list
                            .map(
                              (e) => DropdownMenuItem(
                                value: e.eventId,
                                child: Text(
                                  e.eventName,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (id) => setState(() => _eventId = id),
                      ),
                    ),
                    Expanded(
                      child: selected == null
                          ? const Center(
                              child: Text(
                                'Chọn sự kiện để xem danh sách đăng ký.',
                              ),
                            )
                          : EventLogisticsDashboardScreen(
                              key: ValueKey(selected),
                              eventId: selected,
                              reportMode: true,
                              onSaveFile: widget.onSaveFile,
                              onPrintPdf: widget.onPrintPdf,
                            ),
                    ),
                  ],
                );
        },
      ),
    );
  }
}
