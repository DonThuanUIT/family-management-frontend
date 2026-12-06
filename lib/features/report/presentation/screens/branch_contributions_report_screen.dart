import 'dart:typed_data';

import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:printing/printing.dart';

import '../../../../core/security/rbac_models.dart';
import '../../../../core/widgets/error_message_box.dart';
import '../../../event/presentation/providers/event_providers.dart';
import '../../../genealogy/presentation/providers/genealogy_providers.dart';
import '../../data/models/branch_contributions_report_models.dart';
import '../../data/repositories/branch_contributions_report_repository_impl.dart';
import '../providers/branch_contributions_report_providers.dart';
import '../widgets/branch_comparison_bar_chart_card.dart';
import '../widgets/branch_contributions_filter_bar.dart';
import '../widgets/branch_contributions_summary_cards.dart';
import '../widgets/branch_hierarchy_contribution_table.dart';
import '../widgets/contributions_report_filter_bar.dart';

typedef SaveBranchReportFileCallback = Future<void> Function(
  Uint8List bytes,
  String fileName,
  String ext,
  MimeType mimeType,
);

typedef PrintBranchReportPdfCallback = Future<void> Function(
  Uint8List pdfBytes,
  String jobName,
);

/// Màn hình Báo Cáo Đóng Góp Theo Nhánh Gia Đình (US-69):
/// - Bộ lọc theo Sự kiện, Năm, và Cây nhánh
/// - 4 KPI tổng hợp phạm vi
/// - Biểu đồ cột xếp chồng so sánh mức đóng góp giữa các chi họ
/// - Bảng tổng hợp phân cấp cành nhánh & bảng xếp hạng
/// - Nút xuất Excel / PDF / CSV và In báo cáo
class BranchContributionsReportScreen extends ConsumerStatefulWidget {
  final String? initialEventId;
  final int? initialYear;
  final String? initialBranchId;
  final SaveBranchReportFileCallback? onSaveFile;
  final PrintBranchReportPdfCallback? onPrintPdf;

  const BranchContributionsReportScreen({
    super.key,
    this.initialEventId,
    this.initialYear,
    this.initialBranchId,
    this.onSaveFile,
    this.onPrintPdf,
  });

  @override
  ConsumerState<BranchContributionsReportScreen> createState() =>
      _BranchContributionsReportScreenState();
}

class _BranchContributionsReportScreenState
    extends ConsumerState<BranchContributionsReportScreen> {
  static const Color _primaryColor = Color(0xFF7A1518);
  static const Color _bgColor = Color(0xFFFAF9F5);
  static const Color _subtextColor = Color(0xFF6B584E);

  late BranchContributionsFiltersModel _filters;
  String? _activeAction;

  bool get _isBusy => _activeAction != null;

  @override
  void initState() {
    super.initState();
    _filters = BranchContributionsFiltersModel(
      eventId: widget.initialEventId?.trim().isNotEmpty == true
          ? widget.initialEventId!.trim()
          : null,
      year: widget.initialYear,
      branchId: widget.initialBranchId?.trim().isNotEmpty == true
          ? widget.initialBranchId!.trim()
          : null,
    );
    Future.microtask(() {
      if (!mounted) return;
      final session = ref.read(dualRbacSessionProvider);
      if (session.canViewBranchContributionsReport) {
        ref.read(eventListProvider.notifier).loadEvents();
      }
    });
  }

  BranchContributionsFiltersModel _effectiveFilters(DualRbacSession session) {
    if (session.isBranchScopedForReports) {
      // Để backend tự giới hạn theo cây chi của Trưởng chi (hoặc giữ branchId quản lý).
      final managed = session.managedBranchId?.trim();
      return _filters.copyWith(
        branchId: (managed != null && managed.isNotEmpty) ? managed : null,
        clearBranchId: managed == null || managed.isEmpty,
      );
    }
    return _filters;
  }

  String _safeBaseFileName(BranchContributionsFiltersModel filters) {
    final suffix = [
      if (filters.eventId != null && filters.eventId!.isNotEmpty)
        filters.eventId!.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_'),
      if (filters.year != null) '${filters.year}',
      if (filters.branchId != null && filters.branchId!.isNotEmpty)
        filters.branchId!.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_'),
    ].join('_');
    return suffix.isEmpty
        ? 'bao_cao_dong_gop_theo_nhanh'
        : 'bao_cao_nhanh_$suffix';
  }

  Future<void> _downloadExport(
    BranchReportExportFormat format,
    BranchContributionsFiltersModel filters,
  ) async {
    if (_isBusy) return;
    setState(() => _activeAction = format.queryValue);
    try {
      final repo = ref.read(branchContributionsReportRepositoryProvider);
      final bytes = await repo.exportBranchContributions(
        filters: filters,
        format: format.queryValue,
      );
      final fileName = _safeBaseFileName(filters);

      if (widget.onSaveFile != null) {
        await widget.onSaveFile!(
          bytes,
          fileName,
          format.fileExtension,
          format.mimeType,
        );
      } else if (kIsWeb) {
        await FileSaver.instance.saveFile(
          name: fileName,
          bytes: bytes,
          fileExtension: format.fileExtension,
          mimeType: format.mimeType,
        );
      } else {
        await FileSaver.instance.saveAs(
          name: fileName,
          bytes: bytes,
          fileExtension: format.fileExtension,
          mimeType: format.mimeType,
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Đã xuất báo cáo theo nhánh ${format.label} ($fileName.${format.fileExtension})',
          ),
          backgroundColor: const Color(0xFF2E8B43),
        ),
      );
    } catch (err) {
      if (!mounted) return;
      await showErrorMessageBox(
        context: context,
        title: 'Không Thể Xuất Báo Cáo',
        error: err,
      );
    } finally {
      if (mounted) {
        setState(() => _activeAction = null);
      }
    }
  }

  Future<void> _printReport(
    BranchContributionsFiltersModel filters,
    String scopeTitle,
  ) async {
    if (_isBusy) return;
    setState(() => _activeAction = 'print');
    try {
      final repo = ref.read(branchContributionsReportRepositoryProvider);
      final pdfBytes = await repo.exportBranchContributions(
        filters: filters,
        format: BranchReportExportFormat.pdf.queryValue,
      );
      final jobName = 'Bao cao theo nhanh - $scopeTitle';

      if (widget.onPrintPdf != null) {
        await widget.onPrintPdf!(pdfBytes, jobName);
      } else {
        await Printing.layoutPdf(
          onLayout: (_) async => pdfBytes,
          name: jobName,
        );
      }
    } catch (err) {
      if (!mounted) return;
      await showErrorMessageBox(
        context: context,
        title: 'Không Thể In Báo Cáo',
        error: err,
      );
    } finally {
      if (mounted) {
        setState(() => _activeAction = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(dualRbacSessionProvider);

    if (!session.canViewBranchContributionsReport) {
      return Scaffold(
        backgroundColor: _bgColor,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0.5,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, size: 18),
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/contributions');
              }
            },
          ),
          title: const Text(
            'Báo Cáo Đóng Góp Theo Nhánh',
            style: TextStyle(
              fontFamily: 'Be Vietnam Pro',
              fontSize: 15.5,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1F1610),
            ),
          ),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE6D7BC)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.lock_person_outlined,
                      size: 46,
                      color: _primaryColor,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Phạm Vi Dành Cho Trưởng Tộc & Trưởng Chi',
                      style: TextStyle(
                        fontFamily: 'Merriweather',
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1F1610),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Báo cáo so sánh mức đóng góp giữa các cành nhánh chỉ dành cho Trưởng tộc, Trưởng chi hoặc Quản trị viên. Bạn có thể xem lịch sử đóng góp của bản thân tại mục Đóng Góp Của Tôi.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Be Vietnam Pro',
                        fontSize: 13,
                        color: _subtextColor,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () =>
                          context.push('/contributions/my-history'),
                      style: FilledButton.styleFrom(
                        backgroundColor: _primaryColor,
                      ),
                      icon: const Icon(Icons.history_edu, size: 18),
                      label: const Text('Xem Đóng Góp Của Tôi'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final effectiveFilters = _effectiveFilters(session);
    final reportAsync = ref.watch(
      branchContributionsReportProvider(effectiveFilters),
    );
    final events = ref.watch(eventListProvider).events;
    final branchTreeAsync = ref.watch(branchTreeProvider);
    final branchOptions = branchTreeAsync.maybeWhen(
      data: ContributionsReportFilterBar.flattenBranches,
      orElse: () => const <BranchFilterOption>[],
    );

    final scopeSubtitle = (() {
      final parts = <String>[];
      if (effectiveFilters.eventId != null) {
        final found = events
            .where((e) => e.eventId == effectiveFilters.eventId)
            .firstOrNull;
        parts.add(
          found?.eventName ??
              reportAsync.maybeWhen(
                data: (r) => r.filters.eventName,
                orElse: () => null,
              ) ??
              'Sự kiện ${effectiveFilters.eventId}',
        );
      } else {
        parts.add('Toàn dòng họ');
      }
      if (effectiveFilters.year != null) {
        parts.add('Năm ${effectiveFilters.year}');
      }
      return parts.join(' • ');
    })();

    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          tooltip: 'Quay lại',
          icon: const Icon(
            Icons.arrow_back_ios_new,
            size: 18,
            color: Color(0xFF1F1610),
          ),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/contributions');
            }
          },
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Báo Cáo Đóng Góp Theo Nhánh',
              style: TextStyle(
                fontFamily: 'Be Vietnam Pro',
                fontSize: 15.5,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1F1610),
              ),
            ),
            Text(
              scopeSubtitle,
              style: const TextStyle(
                fontFamily: 'Be Vietnam Pro',
                fontSize: 11.5,
                color: _subtextColor,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Làm mới',
            icon: const Icon(Icons.refresh_rounded, size: 20),
            onPressed: _isBusy
                ? null
                : () => ref.invalidate(
                    branchContributionsReportProvider(effectiveFilters),
                  ),
          ),
          if (reportAsync.hasValue)
            IconButton(
              tooltip: 'In Báo Cáo PDF',
              icon: const Icon(
                Icons.print_outlined,
                size: 20,
                color: _primaryColor,
              ),
              onPressed: _isBusy
                  ? null
                  : () => _printReport(effectiveFilters, scopeSubtitle),
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        color: _primaryColor,
        onRefresh: () async {
          ref.invalidate(branchContributionsReportProvider(effectiveFilters));
          await ref.read(
            branchContributionsReportProvider(effectiveFilters).future,
          );
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1220),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  BranchContributionsFilterBar(
                    filters: effectiveFilters,
                    events: events,
                    branches: branchOptions,
                    isBranchScoped: session.isBranchScopedForReports,
                    managedBranchName: session.branchName,
                    onEventChanged: (val) => setState(() {
                      _filters = val == null
                          ? _filters.copyWith(
                              clearEventId: true,
                              clearEventName: true,
                            )
                          : _filters.copyWith(eventId: val);
                    }),
                    onYearChanged: (val) => setState(() {
                      _filters = val == null
                          ? _filters.copyWith(clearYear: true)
                          : _filters.copyWith(year: val);
                    }),
                    onBranchChanged: (val) => setState(() {
                      _filters = val == null
                          ? _filters.copyWith(clearBranchId: true)
                          : _filters.copyWith(branchId: val);
                    }),
                    onClearFilters: () => setState(() {
                      _filters = const BranchContributionsFiltersModel();
                    }),
                  ),
                  const SizedBox(height: 14),

                  _buildExportToolbar(
                    filters: effectiveFilters,
                    scopeTitle: scopeSubtitle,
                    hasData: reportAsync.hasValue,
                  ),
                  const SizedBox(height: 14),

                  if (!session.isBranchScopedForReports &&
                      effectiveFilters.branchId != null) ...[
                    _buildSubtreeBreadcrumb(
                      effectiveFilters.branchId!,
                      branchOptions,
                    ),
                    const SizedBox(height: 12),
                  ],

                  reportAsync.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: _primaryColor,
                            ),
                            SizedBox(height: 12),
                            Text(
                              'Đang tổng hợp đóng góp đệ quy theo nhánh...',
                              style: TextStyle(
                                fontFamily: 'Be Vietnam Pro',
                                fontSize: 13,
                                color: _subtextColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    error: (err, _) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 28),
                      child: Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFFFCA5A5)),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              size: 42,
                              color: Color(0xFFBA1A1A),
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'Không thể tải báo cáo theo nhánh',
                              style: TextStyle(
                                fontFamily: 'Merriweather',
                                fontSize: 15.5,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1F1610),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              formatErrorMessage(err),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontFamily: 'Be Vietnam Pro',
                                fontSize: 13,
                                color: _subtextColor,
                              ),
                            ),
                            const SizedBox(height: 14),
                            FilledButton.icon(
                              onPressed: () => ref.invalidate(
                                branchContributionsReportProvider(
                                  effectiveFilters,
                                ),
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: _primaryColor,
                              ),
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: const Text('Thử lại'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    data: (report) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        BranchContributionsSummaryCards(
                          summary: report.summary,
                        ),
                        const SizedBox(height: 16),
                        BranchComparisonBarChartCard(report: report),
                        const SizedBox(height: 16),
                        BranchHierarchyContributionTable(
                          report: report,
                          allowSubtreeDrillDown:
                              !session.isBranchScopedForReports,
                          onDrillDownBranch: (branchId) {
                            setState(() {
                              _filters = _filters.copyWith(branchId: branchId);
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSubtreeBreadcrumb(
    String branchId,
    List<BranchFilterOption> options,
  ) {
    final label = options
        .where((o) => o.branchId == branchId)
        .map((o) => o.label.replaceFirst(RegExp(r'^\s*↳\s*'), ''))
        .firstOrNull;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E8),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFEAD49A)),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 6,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.account_tree_outlined,
                size: 16,
                color: Color(0xFF8A520B),
              ),
              const SizedBox(width: 8),
              Text(
                'Đang xem phạm vi cây nhánh: ${label ?? branchId}',
                style: const TextStyle(
                  fontFamily: 'Be Vietnam Pro',
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF5D0E12),
                ),
              ),
            ],
          ),
          TextButton.icon(
            onPressed: () {
              setState(() {
                _filters = _filters.copyWith(clearBranchId: true);
              });
            },
            icon: const Icon(Icons.undo_rounded, size: 16),
            label: const Text('Xem toàn dòng họ'),
            style: TextButton.styleFrom(
              foregroundColor: _primaryColor,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              minimumSize: const Size(0, 30),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExportToolbar({
    required BranchContributionsFiltersModel filters,
    required String scopeTitle,
    required bool hasData,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8DFD8)),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.file_download_outlined,
                size: 18,
                color: _primaryColor,
              ),
              SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Kết xuất báo cáo đối chiếu & xếp hạng chi họ',
                  style: TextStyle(
                    fontFamily: 'Be Vietnam Pro',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF4A3B32),
                  ),
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: (!hasData || _isBusy)
                    ? null
                    : () => _downloadExport(
                        BranchReportExportFormat.xlsx,
                        filters,
                      ),
                icon: _activeAction == 'xlsx'
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.table_chart_outlined, size: 17),
                label: const Text('Xuất Excel'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF1F6E33),
                  side: const BorderSide(color: Color(0xFFA7D7B2)),
                ),
              ),
              FilledButton.icon(
                onPressed: (!hasData || _isBusy)
                    ? null
                    : () => _downloadExport(
                        BranchReportExportFormat.pdf,
                        filters,
                      ),
                icon: _activeAction == 'pdf'
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.picture_as_pdf_outlined, size: 17),
                label: const Text('Xuất PDF'),
                style: FilledButton.styleFrom(
                  backgroundColor: _primaryColor,
                  foregroundColor: Colors.white,
                ),
              ),
              OutlinedButton.icon(
                onPressed: (!hasData || _isBusy)
                    ? null
                    : () => _downloadExport(
                        BranchReportExportFormat.csv,
                        filters,
                      ),
                icon: _activeAction == 'csv'
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.description_outlined, size: 17),
                label: const Text('Xuất CSV'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF4A3B32),
                  side: const BorderSide(color: Color(0xFFD9CFC5)),
                ),
              ),
              OutlinedButton.icon(
                onPressed: (!hasData || _isBusy)
                    ? null
                    : () => _printReport(filters, scopeTitle),
                icon: _activeAction == 'print'
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.print_outlined, size: 17),
                label: const Text('In Báo Cáo'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _primaryColor,
                  side: const BorderSide(color: _primaryColor),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
