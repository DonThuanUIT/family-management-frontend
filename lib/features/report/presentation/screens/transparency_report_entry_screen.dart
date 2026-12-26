import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'report_scaffold.dart';
import '../providers/report_integration_providers.dart';
import 'event_transparency_report_screen.dart';
import 'report_hub_screen.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

import '../../../../core/l10n/app_translator.dart';

/// US-20 supplies event selection; the US-14 report is reused unchanged.
class TransparencyReportEntryScreen extends ConsumerStatefulWidget {
  final String? initialEventId;
  const TransparencyReportEntryScreen({super.key, this.initialEventId});
  @override
  ConsumerState<TransparencyReportEntryScreen> createState() =>
      _TransparencyReportEntryScreenState();
}

class _TransparencyReportEntryScreenState
    extends ConsumerState<TransparencyReportEntryScreen> {
  String? _eventId;
  @override
  void initState() {
    super.initState();
    _eventId = widget.initialEventId;
  }

  @override
  Widget build(BuildContext context) => ReportScaffold(
    title: Text(appTr('Thu chi minh bạch sau sự kiện')),
    body: ref
        .watch(reportEventsProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: ReportIntegrationError(
              onRetry: () => ref.invalidate(reportEventsProvider),
            ),
          ),
          data: (events) {
            final closed = events.where((e) => e.isClosed).toList();
            if (closed.isEmpty) {
              return Center(
                child: Text(
                  appTr('Chưa có sự kiện đã khóa sổ để xem báo cáo minh bạch.'),
                ),
              );
            }
            final selected = closed.any((e) => e.eventId == _eventId)
                ? _eventId
                : null;
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: DropdownButtonFormField<String>(
                    menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
                    borderRadius: AppTheme.dropdownBorderRadius,
                    dropdownColor: AppColors.surface,
                    style: AppTheme.dropdownTextStyle,
                    icon: AppTheme.dropdownIcon,
                    key: ValueKey(selected),
                    initialValue: selected,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: appTr('Chọn sự kiện đã khóa sổ'),
                      border: OutlineInputBorder(),
                    ),
                    items: closed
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
                      ? Center(
                          child: Text(
                            appTr('Chọn sự kiện để xem báo cáo chỉ đọc.'),
                          ),
                        )
                      : EventTransparencyReportScreen(
                          key: ValueKey(selected),
                          eventId: selected,
                        ),
                ),
              ],
            );
          },
        ),
  );
}
