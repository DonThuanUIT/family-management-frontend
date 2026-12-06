import 'dart:typed_data';

import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:printing/printing.dart';

import '../../../../core/security/rbac_models.dart';
import '../../../../core/widgets/error_message_box.dart';
import '../../data/models/annual_fund_flow_report_models.dart';
import '../../data/repositories/annual_fund_flow_report_repository_impl.dart';
import '../providers/annual_fund_flow_report_providers.dart';
import '../widgets/annual_fund_balance_line_chart_card.dart';
import '../widgets/annual_fund_balance_sheet_table.dart';
import '../widgets/annual_fund_flow_filter_bar.dart';
import '../widgets/annual_fund_flow_summary_section.dart';

typedef SaveAnnualFundFlowFileCallback = Future<void> Function(
  Uint8List bytes,
  String fileName,
  String ext,
  MimeType mimeType,
);

typedef PrintAnnualFundFlowPdfCallback = Future<void> Function(
  Uint8List pdfBytes,
  String jobName,
);

/// Màn hình Báo Cáo Sức Khỏe Tài Chính Dòng Họ (US-71):
/// - Bộ lọc khoảng năm tài chính (Từ năm — Đến năm)
/// - Biểu ngữ đối chiếu khớp Sổ cái bất biến (SHA-256) & 4 KPI tổng hợp Quỹ chung
/// - Biểu đồ đường biến động số dư Quỹ chung theo thời gian
/// - Bảng cân đối tài chính nhiều năm (đầu kỳ, thặng dư sự kiện, chi việc lớn, cuối kỳ)
/// - Kết xuất Excel / PDF / CSV và In báo cáo
class AnnualFundFlowReportScreen extends ConsumerStatefulWidget {
  final int? initialFromYear;
  final int? initialToYear;
  final SaveAnnualFundFlowFileCallback? onSaveFile;
  final PrintAnnualFundFlowPdfCallback? onPrintPdf;

  const AnnualFundFlowReportScreen({
    super.key,
    this.initialFromYear,
    this.initialToYear,
    this.onSaveFile,
    this.onPrintPdf,
  });

  @override
  ConsumerState<AnnualFundFlowReportScreen> createState() =>
      _AnnualFundFlowReportScreenState();
}

class _AnnualFundFlowReportScreenState
    extends ConsumerState<AnnualFundFlowReportScreen> {
  static const Color _primaryColor = Color(0xFF7A1518);
  static const Color _bgColor = Color(0xFFFAF9F5);
  static const Color _subtextColor = Color(0xFF6B584E);

  late AnnualFundFlowFiltersModel _filters;
  String? _activeAction;

  bool get _isBusy => _activeAction != null;

  @override
  void initState() {
    super.initState();
    _filters = AnnualFundFlowFiltersModel(
      fromYear: widget.initialFromYear,
      toYear: widget.initialToYear,
    );
  }

  String _safeBaseFileName(AnnualFundFlowFiltersModel filters) {
    final fromPart = filters.fromYear != null ? '${filters.fromYear}' : 'dau';
    final toPart = filters.toYear != null ? '${filters.toYear}' : 'nay';
    return filters.hasActiveFilters
        ? 'suc_khoe_tai_chinh_${fromPart}_$toPart'
        : 'suc_khoe_tai_chinh_dong_ho';
  }

  String _scopeLabel(AnnualFundFlowFiltersModel filters) {
    if (!filters.hasActiveFilters) return 'Toàn bộ lịch sử Quỹ chung';
    final fromStr = filters.fromYear != null ? '${filters.fromYear}' : 'Đầu kỳ';
    final toStr = filters.toYear != null ? '${filters.toYear}' : 'Hiện tại';
    return 'Giai đoạn $fromStr – $toStr';
  }

  Future<void> _downloadExport(
    AnnualFundFlowExportFormat format,
    AnnualFundFlowFiltersModel filters,
  ) async {
    if (_isBusy || !filters.isValidRange) return;
    setState(() => _activeAction = format.queryValue);
    try {
      final repo = ref.read(annualFundFlowReportRepositoryProvider);
      final bytes = await repo.exportAnnualFundFlow(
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
            'Đã xuất báo cáo sức khỏe tài chính ${format.label} ($fileName.${format.fileExtension})',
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
    AnnualFundFlowFiltersModel filters,
    String scopeTitle,
  ) async {
    if (_isBusy || !filters.isValidRange) return;
    setState(() => _activeAction = 'print');
    try {
      final repo = ref.read(annualFundFlowReportRepositoryProvider);
      final pdfBytes = await repo.exportAnnualFundFlow(
        filters: filters,
        format: AnnualFundFlowExportFormat.pdf.queryValue,
      );
      final jobName = 'Suc khoe tai chinh - $scopeTitle';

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

    if (!session.canViewAnnualFundFlowReport) {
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
            'Sức Khỏe Tài Chính Dòng Họ',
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
                      'Phạm Vi Dành Cho Trưởng Tộc & Quản Trị Quỹ Chung',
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
                      'Báo cáo sức khỏe tài chính nhiều năm của Quỹ chung toàn dòng họ chỉ dành cho Trưởng tộc và Quản trị viên hệ thống.',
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
                      onPressed: () {
                        if (session.canViewBranchContributionsReport) {
                          context.push('/reports/branch-contributions');
                        } else {
                          context.go('/contributions');
                        }
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: _primaryColor,
                      ),
                      icon: const Icon(Icons.account_tree_outlined, size: 18),
                      label: Text(
                        session.canViewBranchContributionsReport
                            ? 'Xem Báo Cáo Theo Nhánh'
                            : 'Quay Về Đóng Góp',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final isValidRange = _filters.isValidRange;
    final reportAsync = isValidRange
        ? ref.watch(annualFundFlowReportProvider(_filters))
        : null;
    final scopeTitle = _scopeLabel(_filters);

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
              'Sức Khỏe Tài Chính Dòng Họ',
              style: TextStyle(
                fontFamily: 'Be Vietnam Pro',
                fontSize: 15.5,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1F1610),
              ),
            ),
            Text(
              scopeTitle,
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
          if (isValidRange)
            IconButton(
              tooltip: 'Làm mới',
              icon: const Icon(Icons.refresh_rounded, size: 20),
              onPressed: _isBusy
                  ? null
                  : () =>
                        ref.invalidate(annualFundFlowReportProvider(_filters)),
            ),
          if (reportAsync?.hasValue == true)
            IconButton(
              tooltip: 'In Báo Cáo PDF',
              icon: const Icon(
                Icons.print_outlined,
                size: 20,
                color: _primaryColor,
              ),
              onPressed: _isBusy
                  ? null
                  : () => _printReport(_filters, scopeTitle),
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        color: _primaryColor,
        onRefresh: () async {
          if (!isValidRange) return;
          ref.invalidate(annualFundFlowReportProvider(_filters));
          await ref.read(annualFundFlowReportProvider(_filters).future);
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
                  AnnualFundFlowFilterBar(
                    filters: _filters,
                    onFromYearChanged: (val) => setState(() {
                      _filters = val == null
                          ? _filters.copyWith(clearFromYear: true)
                          : _filters.copyWith(fromYear: val);
                    }),
                    onToYearChanged: (val) => setState(() {
                      _filters = val == null
                          ? _filters.copyWith(clearToYear: true)
                          : _filters.copyWith(toYear: val);
                    }),
                    onPresetSelected: (preset) =>
                        setState(() => _filters = preset),
                    onClearFilters: () => setState(
                      () => _filters = const AnnualFundFlowFiltersModel(),
                    ),
                  ),
                  const SizedBox(height: 14),

                  _buildActionToolbar(
                    filters: _filters,
                    scopeTitle: scopeTitle,
                    hasData: reportAsync?.hasValue == true,
                  ),
                  const SizedBox(height: 14),

                  if (!isValidRange || reportAsync == null)
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFFCA5A5)),
                      ),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.date_range_outlined,
                            size: 38,
                            color: Color(0xFFBA1A1A),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Khoảng năm lọc chưa hợp lệ',
                            style: TextStyle(
                              fontFamily: 'Merriweather',
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1F1610),
                            ),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: () => setState(
                              () =>
                                  _filters = const AnnualFundFlowFiltersModel(),
                            ),
                            icon: const Icon(Icons.undo_rounded, size: 17),
                            label: const Text('Khôi phục toàn bộ các năm'),
                          ),
                        ],
                      ),
                    )
                  else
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
                                'Đang tổng hợp dòng tiền Sổ cái qua các năm...',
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
                                'Không thể tải báo cáo sức khỏe tài chính',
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
                                  annualFundFlowReportProvider(_filters),
                                ),
                                style: FilledButton.styleFrom(
                                  backgroundColor: _primaryColor,
                                ),
                                icon: const Icon(
                                  Icons.refresh_rounded,
                                  size: 18,
                                ),
                                label: const Text('Thử lại'),
                              ),
                            ],
                          ),
                        ),
                      ),
                      data: (report) => Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AnnualFundFlowSummarySection(
                            report: report,
                            onOpenLedger: () => context.push('/finance/ledger'),
                          ),
                          const SizedBox(height: 16),
                          AnnualFundBalanceLineChartCard(
                            points: report.balanceTrend,
                          ),
                          const SizedBox(height: 16),
                          AnnualFundBalanceSheetTable(report: report),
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

  Widget _buildActionToolbar({
    required AnnualFundFlowFiltersModel filters,
    required String scopeTitle,
    required bool hasData,
  }) {
    final canExport = hasData && !_isBusy && filters.isValidRange;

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
          Wrap(
            spacing: 8,
            runSpacing: 8,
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
                  SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Kết xuất & Đối chiếu Sổ cái',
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
              OutlinedButton.icon(
                onPressed: _isBusy
                    ? null
                    : () => context.push('/finance/ledger'),
                icon: const Icon(Icons.verified_user_outlined, size: 17),
                label: const Text('Sổ Cái Quỹ Chung'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF0F766E),
                  side: const BorderSide(color: Color(0xFF0F766E), width: 1.2),
                  backgroundColor: const Color(0xFFECFDF5),
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: !canExport
                    ? null
                    : () => _downloadExport(
                        AnnualFundFlowExportFormat.xlsx,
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
                onPressed: !canExport
                    ? null
                    : () => _downloadExport(
                        AnnualFundFlowExportFormat.pdf,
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
                onPressed: !canExport
                    ? null
                    : () => _downloadExport(
                        AnnualFundFlowExportFormat.csv,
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
                onPressed: !canExport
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
