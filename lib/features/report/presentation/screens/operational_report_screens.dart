import 'dart:typed_data';

import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/heritage_card.dart';
import 'report_scaffold.dart';
import '../../../task/data/models/task_models.dart';
import '../../data/models/operational_report_models.dart';
import '../../data/repositories/operational_report_repository_impl.dart';
import '../providers/operational_report_providers.dart';
import '../providers/report_integration_providers.dart';
import '../../../../core/theme/app_theme.dart';

import '../../../../core/l10n/app_translator.dart';

typedef SaveOperationalReport = Future<bool> Function(
  Uint8List bytes,
  String name,
  String format,
);
typedef PrintOperationalReport = Future<bool> Function(
  Uint8List bytes,
  String name,
);

/// Three fixed operational reports; business totals and exports are supplied by the same server queries.
class OperationalReportScreen extends ConsumerStatefulWidget {
  final String kind;
  final SaveOperationalReport? onSave;
  final PrintOperationalReport? onPrint;
  const OperationalReportScreen({
    super.key,
    required this.kind,
    this.onSave,
    this.onPrint,
  });
  @override
  ConsumerState<OperationalReportScreen> createState() =>
      _OperationalReportScreenState();
}

class _OperationalReportScreenState
    extends ConsumerState<OperationalReportScreen> {
  String? _branch, _event, _status;
  String _group = 'generation';
  bool _busy = false;
  bool get _tasks => widget.kind == 'task-progress';
  ReportQuery get _query => (
    kind: widget.kind,
    branchId: _branch,
    groupBy: _group,
    eventId: _event,
    status: _status,
  );
  String get _title => switch (widget.kind) {
    'genealogy' => appTr('Báo cáo cây gia phả'),
    'members' => appTr('Báo cáo thành viên'),
    _ => appTr('Báo cáo tiến độ công việc'),
  };

  Future<void> _export(String format, {bool print = false}) async {
    setState(() => _busy = true);
    final query = _query;
    try {
      final bytes = await ref
          .read(operationalReportRepositoryProvider)
          .export(query, format);
      bool done;
      if (print) {
        done = widget.onPrint != null
            ? await widget.onPrint!(bytes, _title)
            : await Printing.layoutPdf(
                onLayout: (_) async => bytes,
                name: _title,
              );
      } else if (widget.onSave != null) {
        done = await widget.onSave!(bytes, widget.kind, format);
      } else {
        final mime = switch (format) {
          'pdf' => MimeType.pdf,
          'csv' => MimeType.csv,
          _ => MimeType.microsoftExcel,
        };
        final saved = kIsWeb
            ? await FileSaver.instance.saveFile(
                name: widget.kind,
                bytes: bytes,
                fileExtension: format,
                mimeType: mime,
              )
            : await FileSaver.instance.saveAs(
                name: widget.kind,
                bytes: bytes,
                fileExtension: format,
                mimeType: mime,
              );
        done = saved != null && saved.isNotEmpty;
      }
      if (mounted && done) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              print
                  ? appTr('Đã gửi báo cáo để in.')
                  : appTr('Đã lưu báo cáo $format.'),
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              appTr(
                'Không thể ${print ? 'in' : 'xuất'} báo cáo. Vui lòng thử lại.',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _error(VoidCallback retry) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(appTr('Không tải được báo cáo.')),
      TextButton(onPressed: retry, child: Text(appTr('Thử lại'))),
    ],
  );
  Widget _dropdown(
    String label,
    String? value,
    List<DropdownMenuItem<String>> items,
    ValueChanged<String?> change, {
    String? key,
    bool wrapItems = false,
  }) => SizedBox(
    width: wrapItems ? 360 : 280,
    child: DropdownButtonFormField<String>(
      menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
      borderRadius: AppTheme.dropdownBorderRadius,
      dropdownColor: AppColors.surface,
      style: AppTheme.dropdownTextStyle,
      icon: AppTheme.dropdownIcon,
      key: ValueKey(key ?? label),
      initialValue: value,
      isExpanded: true,
      isDense: !wrapItems,
      itemHeight: wrapItems ? null : kMinInteractiveDimension,
      selectedItemBuilder: wrapItems
          ? (_) => [
              for (final item in items)
                if (item.value == value)
                  item.child
                else
                  const SizedBox.shrink(),
            ]
          : null,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      items: items,
      onChanged: _busy ? null : change,
    ),
  );
  List<DropdownMenuItem<String>> _branches(List<ReportBranch> roots) {
    final result = <DropdownMenuItem<String>>[
      DropdownMenuItem(
        value: '',
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Text(appTr('Tất cả nhánh có thể xem')),
        ),
      ),
    ];
    void add(ReportBranch b, String path) {
      final name = path.isEmpty ? b.name : '$path → ${b.name}';
      result.add(
        DropdownMenuItem(
          value: b.id,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(name),
          ),
        ),
      );
      for (final c in b.children) {
        add(c, name);
      }
    }

    for (final b in roots) {
      add(b, '');
    }
    return result;
  }

  Widget _people(List<ReportPerson> people) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final p in people)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            p.status == 'Deceased' ? Icons.history_edu : Icons.person_outline,
          ),
          title: Text(p.name),
          subtitle: Text(
            appTr(
              '${p.id} · Đời ${p.generation ?? 'chưa xác định'} · ${p.branch} · ${p.status == 'Deceased' ? 'Đã mất' : 'Còn sống'}',
            ),
          ),
        ),
    ],
  );
  Widget _tree(ReportBranch b, String path, [int depth = 0]) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: EdgeInsets.only(
          top: 12,
          left: (depth * 12).clamp(0, 48).toDouble(),
        ),
        child: HeritageCard(
          padding: const EdgeInsets.all(12),
          leftAccentColor: AppColors.primary,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                path.isEmpty ? b.name : '$path → ${b.name}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(
                appTrArgs('Đời {generation} · {count} thành viên trong nhánh', {
                  'generation':
                      b.generation?.toString() ?? appTr('Chưa xác định'),
                  'count': b.members.length.toString(),
                }),
              ),
              _people(b.members),
            ],
          ),
        ),
      ),
      for (final c in b.children)
        _tree(c, path.isEmpty ? b.name : '$path → ${b.name}', depth + 1),
    ],
  );
  Widget _genealogy() {
    final query = _query;
    final scope = (
      kind: widget.kind,
      branchId: null as String?,
      groupBy: 'generation',
      eventId: null as String?,
      status: null as String?,
    );
    final options = ref.watch(genealogyReportProvider(scope));
    return ref
        .watch(genealogyReportProvider(query))
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) =>
              _error(() => ref.invalidate(genealogyReportProvider(query))),
          data: (r) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              options.when(
                data: (s) => _dropdown(
                  appTr('Chọn nhánh gia đình'),
                  _branch ?? '',
                  _branches(s.branches),
                  (v) => setState(() => _branch = v == '' ? null : v),
                  wrapItems: true,
                ),
                loading: () => const LinearProgressIndicator(),
                error: (_, _) => _error(
                  () => ref.invalidate(genealogyReportProvider(scope)),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                appTr(
                  'Tổng: ${r.total} · Còn sống: ${r.living} · Đã mất: ${r.deceased}',
                ),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (r.total > 0 && r.living + r.deceased == r.total)
                _MemberBreakdown(living: r.living, deceased: r.deceased),
              _actions(),
              if (widget.kind == 'genealogy' && r.branches.isEmpty)
                Text(appTr('Chưa có thông tin gia phả cho các nhánh đã chọn.')),
              if (widget.kind != 'genealogy' &&
                  r.groups.length > 1 &&
                  r.total > 0)
                for (final group in r.groups)
                  _ReportBar(
                    label: group.label,
                    count: group.total,
                    total: r.total,
                  ),
              if (widget.kind == 'genealogy')
                ...r.branches.map((b) => _tree(b, ''))
              else
                ...r.groups.map(
                  (g) => Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: HeritageCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            appTr(
                              '${g.label} — ${g.total} người; sống: ${g.living}; mất: ${g.deceased}',
                            ),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          _people(g.members),
                        ],
                      ),
                    ),
                  ),
                ),
              if (widget.kind == 'members' &&
                  r.total == 0 &&
                  r.branches.isNotEmpty)
                Text(appTr('Chưa tìm thấy thành viên phù hợp.')),
            ],
          ),
        );
  }

  Widget _actions() => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final format in ['pdf', 'xlsx', 'csv'])
          OutlinedButton(
            onPressed: _busy ? null : () => _export(format),
            child: Text(appTr('Tải ${format.toUpperCase()}')),
          ),
        OutlinedButton.icon(
          onPressed: _busy ? null : () => _export('pdf', print: true),
          icon: const Icon(Icons.print_outlined),
          label: Text(appTr('In báo cáo')),
        ),
        if (_busy)
          const SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(),
          ),
      ],
    ),
  );
  String _date(DateTime? value) => value == null
      ? appTr('Chưa xác định')
      : AppFormatters.formatDateTime(value.toLocal());
  Future<void> _refreshTasks() async {
    final query = _query;
    ref.invalidate(reportEventsProvider);
    try {
      final events = await ref.refresh(taskProgressReportEventsProvider.future);
      if (mounted &&
          _query == query &&
          events.any((e) => e.eventId == query.eventId)) {
        ref.invalidate(taskProgressReportProvider(query));
      }
    } catch (_) {
      // The events provider renders its own error and retry state.
    }
  }

  Widget _taskReport() {
    final query = _query;
    return ref
        .watch(taskProgressReportProvider(query))
        .when(
          loading: () => const CircularProgressIndicator(),
          error: (_, _) => _error(_refreshTasks),
          data: (r) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(r.eventName, style: Theme.of(context).textTheme.titleLarge),
              Text(
                appTr(
                  'Tổng: ${r.total} · Hoàn thành: ${r.completed} · Quá hạn: ${r.overdue}',
                ),
              ),
              Text(
                r.averageProgress == null
                    ? appTr('Chưa có thông tin về tiến độ trung bình.')
                    : appTrArgs(
                        'Tiến độ trung bình của {count} công việc đã cập nhật: {percent}%',
                        {
                          'count': r.knownProgress.toString(),
                          'percent': r.averageProgress!.toStringAsFixed(1),
                        },
                      ),
              ),
              if (r.total > 0)
                _ReportBar(
                  label: appTr('Tỷ lệ hoàn thành'),
                  count: r.completed,
                  total: r.total,
                ),
              _actions(),
              if (r.tasks.isEmpty)
                Text(appTr('Chưa có công việc phù hợp với lựa chọn của bạn.')),
              for (final t in r.tasks)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: HeritageCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.name,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(TaskStatusEnum.fromCode(t.status).displayName),
                        Text(
                          appTr(
                            'Phụ trách: ${t.assignee.isEmpty ? 'Chưa giao' : t.assignee}',
                          ),
                        ),
                        Text(appTr('Hạn chót: ${_date(t.deadline)}')),
                        Text(
                          appTr(
                            'Tiến độ: ${t.progress == null ? 'Chưa xác định' : '${t.progress}%'}',
                          ),
                        ),
                        if (t.note.isNotEmpty) Text(t.note),
                        Text(appTr('Hoàn thành lúc: ${_date(t.completedAt)}')),
                        Text(formatTaskDelay(t.delay)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    if (_tasks) {
      ref.listen(taskProgressReportEventsProvider, (_, next) {
        final allowed = next.asData?.value;
        if (allowed != null && !allowed.any((e) => e.eventId == _event)) {
          _event = null;
        }
      });
    }
    return ReportScaffold(
      title: Text(_title),
      actions: [
        IconButton(
          tooltip: appTr('Làm mới báo cáo'),
          onPressed: _busy
              ? null
              : () {
                  if (_tasks) {
                    _refreshTasks();
                  } else {
                    ref.invalidate(genealogyReportProvider);
                  }
                },
          icon: const Icon(Icons.refresh),
        ),
      ],
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.kind == 'members')
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _dropdown(appTr('Cách nhóm thành viên'), _group, [
                  DropdownMenuItem(
                    value: 'generation',
                    child: Text(appTr('Theo thế hệ')),
                  ),
                  DropdownMenuItem(
                    value: 'branch',
                    child: Text(appTr('Theo nhánh')),
                  ),
                ], (v) => setState(() => _group = v!)),
              ),
            if (_tasks) ...[
              ref
                  .watch(taskProgressReportEventsProvider)
                  .when(
                    skipLoadingOnRefresh: false,
                    loading: () => const CircularProgressIndicator(),
                    error: (_, _) =>
                        _error(() => ref.invalidate(reportEventsProvider)),
                    data: (events) {
                      final selected = events.any((e) => e.eventId == _event)
                          ? _event
                          : null;
                      return events.isEmpty
                          ? Text(
                              appTr(
                                'Chưa có sự kiện để xem tiến độ công việc.',
                              ),
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _dropdown(
                                  appTr('Chọn sự kiện'),
                                  selected,
                                  events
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
                                  (v) => setState(() => _event = v),
                                ),
                                const SizedBox(height: 12),
                                _dropdown(
                                  appTr('Tình trạng công việc'),
                                  _status ?? '',
                                  [
                                    DropdownMenuItem(
                                      value: '',
                                      child: Text(appTr('Tất cả')),
                                    ),
                                    for (final s in TaskStatusEnum.values)
                                      DropdownMenuItem(
                                        value: s.code,
                                        child: Text(s.displayName),
                                      ),
                                  ],
                                  (v) => setState(
                                    () => _status = v == '' ? null : v,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                if (selected != null)
                                  _taskReport()
                                else
                                  Text(
                                    appTr(
                                      'Chọn sự kiện để xem báo cáo công việc.',
                                    ),
                                  ),
                              ],
                            );
                    },
                  ),
            ] else
              _genealogy(),
          ],
        ),
      ),
    );
  }
}

String formatTaskDelay(int? minutes) {
  if (minutes == null) return appTr('Chưa rõ thời gian quá hạn');
  if (minutes <= 0) return appTr('Không quá hạn');
  final duration = Duration(minutes: minutes);
  final days = duration.inDays;
  final hours = duration.inHours % 24;
  final rest = duration.inMinutes % 60;
  final parts = [
    if (days > 0) appTrArgs('{n} ngày', {'n': days.toString()}),
    if (hours > 0) appTrArgs('{n} giờ', {'n': hours.toString()}),
    if (rest > 0) appTrArgs('{n} phút', {'n': rest.toString()}),
  ];
  return appTrArgs('Quá hạn {duration}', {'duration': parts.join(' ')});
}

class _ReportBar extends StatelessWidget {
  const _ReportBar({
    required this.label,
    required this.count,
    required this.total,
  });
  final String label;
  final int count, total;
  @override
  Widget build(BuildContext context) {
    final fraction = count / total;
    final text =
        '$label · $count/$total (${(100 * fraction).toStringAsFixed(1).replaceAll('.', ',')}%)';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Tooltip(
        message: text,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(text, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: fraction,
              minHeight: 8,
              semanticsLabel: label,
              color: AppColors.primary,
              backgroundColor: AppColors.primarySoft,
            ),
          ],
        ),
      ),
    );
  }
}

class _MemberBreakdown extends StatelessWidget {
  const _MemberBreakdown({required this.living, required this.deceased});
  final int living, deceased;
  @override
  Widget build(BuildContext context) {
    final fraction = living / (living + deceased);
    final percent =
        '${(fraction * 100).toStringAsFixed(1).replaceAll('.', ',')}%';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Tooltip(
            message: appTr('Còn sống $percent'),
            child: SizedBox.square(
              dimension: 76,
              child: CircularProgressIndicator(
                strokeWidth: 10,
                value: fraction,
                color: AppColors.emerald,
                backgroundColor: AppColors.inkMuted,
                semanticsLabel: appTr('Tỷ lệ còn sống'),
              ),
            ),
          ),
          const SizedBox(width: 22),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final item in [
                  (AppColors.emerald, appTr('Còn sống: $living · $percent')),
                  (AppColors.inkMuted, appTr('Đã mất: $deceased')),
                ])
                  Row(
                    children: [
                      Icon(Icons.circle, size: 12, color: item.$1),
                      const SizedBox(width: 6),
                      Expanded(child: Text(item.$2)),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
