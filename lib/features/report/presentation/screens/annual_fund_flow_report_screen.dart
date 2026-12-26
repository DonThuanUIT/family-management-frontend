import 'dart:typed_data';

import '../utils/report_file_saver.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:printing/printing.dart';

import '../../../../core/security/rbac_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/error_message_box.dart';
import '../../../../core/widgets/heritage_card.dart';
import '../../../../core/widgets/heritage_page_header.dart';
import '../../../../core/widgets/heritage_shell_scope.dart';
import '../../../../core/widgets/heritage_status_badge.dart';
import '../../../shared/presentation/widgets/heritage_nav_bar.dart';
import '../../data/models/annual_fund_flow_report_models.dart';
import '../../data/repositories/annual_fund_flow_report_repository_impl.dart';
import '../providers/annual_fund_flow_report_providers.dart';
import '../widgets/annual_fund_balance_line_chart_card.dart';
import '../widgets/annual_fund_balance_sheet_table.dart';
import '../widgets/annual_fund_flow_filter_bar.dart';
import '../widgets/annual_fund_flow_summary_section.dart';

import '../../../../core/l10n/app_translator.dart';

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
  static const Color _primaryColor = AppColors.primary;
  static const Color _bgColor = AppColors.canvas;
  static const Color _subtextColor = AppColors.inkSecondary;

  PreferredSizeWidget _buildStandaloneAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.surface,
      elevation: 0.5,
      surfaceTintColor: Colors.transparent,
      leading: IconButton(
        tooltip: appTr('Quay lại'),
        icon: const Icon(
          Icons.arrow_back_ios_new,
          size: 18,
          color: AppColors.ink,
        ),
        onPressed: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/contributions');
          }
        },
      ),
      title: Text(
        appTr('Báo Cáo Tài Chính'),
        style: TextStyle(
          fontFamily: AppTypography.sans,
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
      ),
    );
  }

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
    if (!filters.hasActiveFilters) return appTr('Toàn bộ lịch sử Quỹ chung');
    final fromStr = filters.fromYear != null
        ? '${filters.fromYear}'
        : appTr('Đầu kỳ');
    final toStr = filters.toYear != null
        ? '${filters.toYear}'
        : appTr('Hiện tại');
    return appTr('Giai đoạn $fromStr – $toStr');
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
      } else {
        final saved = await saveReportFile(
          bytes: bytes,
          name: fileName,
          fileExtension: format.fileExtension,
          mimeType: format.mimeType,
        );
        if (!saved) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                appTr('Không thể lưu tệp báo cáo. Vui lòng thử lại.'),
              ),
              backgroundColor: Color(0xFFB3261E),
            ),
          );
          return;
        }
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            appTr(
              'Đã xuất báo cáo sức khỏe tài chính ${format.label} ($fileName.${format.fileExtension})',
            ),
          ),
          backgroundColor: const Color(0xFF2E8B43),
        ),
      );
    } catch (err) {
      if (!mounted) return;
      await showErrorMessageBox(
        context: context,
        title: appTr('Không Thể Xuất Báo Cáo'),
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
        title: appTr('Không Thể In Báo Cáo'),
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
        backgroundColor: HeritageShellScope.scaffoldBackgroundColor(
          context,
          _bgColor,
        ),
        appBar: HeritageShellScope.appBarOrNull(
          context,
          _buildStandaloneAppBar(context),
        ),
        bottomNavigationBar: const HeritageBottomNavBar(
          currentRoute: '/reports/annual-fund-flow',
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  HeritagePageHeader(
                    title: appTr('Sức Khỏe Tài Chính Dòng Họ'),
                    badges: [
                      HeritageStatusBadge(
                        label: appTr('Phân quyền báo cáo'),
                        tone: HeritageBadgeTone.amber,
                        icon: Icons.lock_person_outlined,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  HeritageCard(
                    padding: const EdgeInsets.all(22),
                    borderRadius: AppRadius.lg,
                    topAccentColor: _primaryColor,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.lock_person_outlined,
                          size: 46,
                          color: _primaryColor,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          appTr(
                            'Phạm Vi Dành Cho Trưởng Tộc & Quản Trị Quỹ Chung',
                          ),
                          style: TextStyle(
                            fontFamily: AppTypography.serif,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.ink,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          appTr(
                            'Báo cáo sức khỏe tài chính nhiều năm của Quỹ chung toàn dòng họ chỉ dành cho Trưởng tộc và Quản trị viên hệ thống.',
                          ),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: AppTypography.sans,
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
                          icon: const Icon(
                            Icons.account_tree_outlined,
                            size: 18,
                          ),
                          label: Text(
                            session.canViewBranchContributionsReport
                                ? appTr('Xem Báo Cáo Theo Nhánh')
                                : appTr('Quay Về Đóng Góp'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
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
      backgroundColor: HeritageShellScope.scaffoldBackgroundColor(
        context,
        _bgColor,
      ),
      appBar: HeritageShellScope.appBarOrNull(
        context,
        _buildStandaloneAppBar(context),
      ),
      bottomNavigationBar: const HeritageBottomNavBar(
        currentRoute: '/reports/annual-fund-flow',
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
                  HeritagePageHeader(
                    title: appTr('Sức Khỏe Tài Chính Dòng Họ'),
                    subtitle: scopeTitle,
                    badges: [
                      HeritageStatusBadge(
                        label: appTr('Quỹ chung nhiều năm'),
                        tone: HeritageBadgeTone.gold,
                        icon: Icons.monitor_heart_outlined,
                      ),
                    ],
                    actions: [
                      if (isValidRange)
                        IconButton(
                          tooltip: appTr('Làm mới'),
                          icon: const Icon(Icons.refresh_rounded, size: 20),
                          onPressed: _isBusy
                              ? null
                              : () => ref.invalidate(
                                  annualFundFlowReportProvider(_filters),
                                ),
                        ),
                      if (reportAsync?.hasValue == true)
                        IconButton(
                          tooltip: appTr('In Báo Cáo PDF'),
                          icon: const Icon(
                            Icons.print_outlined,
                            size: 20,
                            color: _primaryColor,
                          ),
                          onPressed: _isBusy
                              ? null
                              : () => _printReport(_filters, scopeTitle),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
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
                    HeritageCard(
                      padding: const EdgeInsets.all(24),
                      borderRadius: AppRadius.lg,
                      borderColor: AppColors.danger.withValues(alpha: 0.35),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.date_range_outlined,
                            size: 38,
                            color: AppColors.danger,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            appTr('Khoảng năm lọc chưa hợp lệ'),
                            style: TextStyle(
                              fontFamily: AppTypography.serif,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: () => setState(
                              () =>
                                  _filters = const AnnualFundFlowFiltersModel(),
                            ),
                            icon: const Icon(Icons.undo_rounded, size: 17),
                            label: Text(appTr('Khôi phục toàn bộ các năm')),
                          ),
                        ],
                      ),
                    )
                  else
                    reportAsync.when(
                      loading: () => Padding(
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
                                appTr(
                                  'Đang tổng hợp dòng tiền Sổ cái qua các năm...',
                                ),
                                style: TextStyle(
                                  fontFamily: AppTypography.sans,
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
                        child: HeritageCard(
                          padding: const EdgeInsets.all(22),
                          borderRadius: AppRadius.lg,
                          borderColor: AppColors.danger.withValues(alpha: 0.35),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                size: 42,
                                color: AppColors.danger,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                appTr(
                                  'Không thể tải báo cáo sức khỏe tài chính',
                                ),
                                style: TextStyle(
                                  fontFamily: AppTypography.serif,
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.ink,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                formatErrorMessage(err),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontFamily: AppTypography.sans,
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
                                label: Text(appTr('Thử lại')),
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

    return HeritageCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      borderRadius: AppRadius.md,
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
              Row(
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
                      appTr('Kết xuất & Đối chiếu Sổ cái'),
                      style: TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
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
                label: Text(appTr('Sổ Cái Quỹ Chung')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.tealLedger,
                  side: const BorderSide(
                    color: AppColors.tealLedger,
                    width: 1.2,
                  ),
                  backgroundColor: AppColors.emeraldSoft,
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
                label: Text(appTr('Xuất Excel')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.emerald,
                  side: BorderSide(
                    color: AppColors.emerald.withValues(alpha: 0.45),
                  ),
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
                label: Text(appTr('Xuất PDF')),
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
                label: Text(appTr('Xuất CSV')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.inkSecondary,
                  side: const BorderSide(color: AppColors.borderStrong),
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
                label: Text(appTr('In Báo Cáo')),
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
