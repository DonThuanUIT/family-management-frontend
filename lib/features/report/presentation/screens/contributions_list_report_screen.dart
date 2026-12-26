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
import '../../../event/presentation/providers/event_providers.dart';
import '../../../genealogy/presentation/providers/genealogy_providers.dart';
import '../../../shared/presentation/widgets/heritage_nav_bar.dart';
import '../../data/models/contributions_list_report_models.dart';
import '../../data/repositories/contributions_report_repository_impl.dart';
import '../providers/contributions_report_providers.dart';
import '../widgets/contributions_hall_presentation_view.dart';
import '../widgets/contributions_list_table_section.dart';
import '../widgets/contributions_report_filter_bar.dart';
import '../widgets/contributions_report_summary_bar.dart';

import '../../../../core/l10n/app_translator.dart';

typedef SaveContributionsReportFileCallback = Future<void> Function(
  Uint8List bytes,
  String fileName,
  String ext,
  MimeType mimeType,
);

typedef PrintContributionsReportPdfCallback = Future<void> Function(
  Uint8List pdfBytes,
  String jobName,
);

/// Màn hình Báo Cáo Danh Sách Đóng Góp Sự Kiện (Bảng kê công đức trang trọng,
/// chế độ trình chiếu tại Từ Đường, xuất Excel/CSV/PDF và in bảng tin - US-68).
class ContributionsListReportScreen extends ConsumerStatefulWidget {
  final String? initialEventId;
  final String? initialBranchId;
  final SaveContributionsReportFileCallback? onSaveFile;
  final PrintContributionsReportPdfCallback? onPrintPdf;

  const ContributionsListReportScreen({
    super.key,
    this.initialEventId,
    this.initialBranchId,
    this.onSaveFile,
    this.onPrintPdf,
  });

  @override
  ConsumerState<ContributionsListReportScreen> createState() =>
      _ContributionsListReportScreenState();
}

class _ContributionsListReportScreenState
    extends ConsumerState<ContributionsListReportScreen> {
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

  late ContributionsReportFiltersModel _filters;
  int _page = 0;
  int _size = 20;
  bool _presentationMode = false;
  String? _activeAction;
  bool _scopedInitialized = false;

  bool get _isBusy => _activeAction != null;

  @override
  void initState() {
    super.initState();
    _filters = ContributionsReportFiltersModel(
      eventId: widget.initialEventId?.trim().isNotEmpty == true
          ? widget.initialEventId!.trim()
          : null,
      branchId: widget.initialBranchId?.trim().isNotEmpty == true
          ? widget.initialBranchId!.trim()
          : null,
    );
    Future.microtask(() {
      if (!mounted) return;
      final session = ref.read(dualRbacSessionProvider);
      if (session.canViewContributionsListReport) {
        ref.read(eventListProvider.notifier).loadEvents();
      }
    });
  }

  ContributionsReportQuery _effectiveQuery(DualRbacSession session) {
    var effectiveFilters = _filters;
    if (session.isBranchScopedForReports &&
        session.managedBranchId != null &&
        session.managedBranchId!.trim().isNotEmpty) {
      effectiveFilters = effectiveFilters.copyWith(
        branchId: session.managedBranchId!.trim(),
      );
    }
    return ContributionsReportQuery(
      filters: effectiveFilters,
      page: _page,
      size: _size,
    );
  }

  String _safeBaseFileName(ContributionsReportFiltersModel filters) {
    if (filters.eventId != null && filters.eventId!.trim().isNotEmpty) {
      final safeEvent = filters.eventId!.trim().replaceAll(
        RegExp(r'[^a-zA-Z0-9_-]'),
        '_',
      );
      return 'bang_ke_cong_duc_$safeEvent';
    }
    return 'bang_ke_cong_duc_dong_ho';
  }

  Future<void> _downloadExport(
    ContributionsExportFormat format,
    ContributionsReportFiltersModel filters,
  ) async {
    if (_isBusy) return;
    setState(() => _activeAction = format.queryValue);
    try {
      final repo = ref.read(contributionsReportRepositoryProvider);
      final bytes = await repo.exportContributionsList(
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
              'Đã xuất bảng kê công đức ${format.label} ($fileName.${format.fileExtension})',
            ),
          ),
          backgroundColor: const Color(0xFF2E8B43),
        ),
      );
    } catch (err) {
      if (!mounted) return;
      await showErrorMessageBox(
        context: context,
        title: appTr('Không Thể Xuất Bảng Kê'),
        error: err,
      );
    } finally {
      if (mounted) {
        setState(() => _activeAction = null);
      }
    }
  }

  Future<void> _printReport(
    ContributionsReportFiltersModel filters,
    String title,
  ) async {
    if (_isBusy) return;
    setState(() => _activeAction = 'print');
    try {
      final repo = ref.read(contributionsReportRepositoryProvider);
      final pdfBytes = await repo.exportContributionsList(
        filters: filters,
        format: ContributionsExportFormat.pdf.queryValue,
      );
      final jobName = 'Bang ke cong duc - $title';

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
        title: appTr('Không Thể In Bảng Kê'),
        error: err,
      );
    } finally {
      if (mounted) {
        setState(() => _activeAction = null);
      }
    }
  }

  Future<void> _pickDate({required bool isFrom}) async {
    final now = DateTime.now();
    final initial = isFrom
        ? (_filters.from ?? _filters.to ?? now)
        : (_filters.to ?? _filters.from ?? now);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: isFrom ? appTr('Chọn từ ngày') : appTr('Chọn đến ngày'),
    );
    if (picked == null || !mounted) return;

    final nextFrom = isFrom ? picked : _filters.from;
    final nextTo = isFrom ? _filters.to : picked;

    if (nextFrom != null && nextTo != null && nextFrom.isAfter(nextTo)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(appTr('Ngày bắt đầu không thể sau ngày kết thúc.')),
          backgroundColor: Color(0xFFBA1A1A),
        ),
      );
      return;
    }

    setState(() {
      _filters = isFrom
          ? _filters.copyWith(from: picked)
          : _filters.copyWith(to: picked);
      _page = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(dualRbacSessionProvider);

    if (!session.canViewContributionsListReport) {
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
          currentRoute: '/reports/contributions-list',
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
                    title: appTr('Bảng Kê Công Đức & Đóng Góp'),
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
                          appTr('Phạm Vi Dành Cho Quản Lý Quỹ Họ'),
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
                            'Bảng kê tổng hợp công đức theo chi và toàn dòng họ được phân quyền cho Trưởng tộc, Trưởng chi hoặc Quản trị viên. Bạn có thể xem chi tiết các khoản đóng góp của bản thân tại mục Đóng Góp Của Tôi.',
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
                          onPressed: () =>
                              context.push('/contributions/my-history'),
                          style: FilledButton.styleFrom(
                            backgroundColor: _primaryColor,
                          ),
                          icon: const Icon(Icons.history_edu, size: 18),
                          label: Text(appTr('Xem Đóng Góp Của Tôi')),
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

    if (!_scopedInitialized) {
      _scopedInitialized = true;
      if (session.isBranchScopedForReports &&
          session.managedBranchId != null &&
          session.managedBranchId!.trim().isNotEmpty) {
        _filters = _filters.copyWith(branchId: session.managedBranchId!.trim());
      }
    }

    final query = _effectiveQuery(session);
    final reportAsync = ref.watch(contributionsListReportProvider(query));
    final events = ref.watch(eventListProvider).events;
    final branchTreeAsync = ref.watch(branchTreeProvider);
    final branchOptions = branchTreeAsync.maybeWhen(
      data: ContributionsReportFilterBar.flattenBranches,
      orElse: () => const <BranchFilterOption>[],
    );

    final activeEventTitle = (() {
      if (query.filters.eventId == null) return appTr('TOÀN DÒNG HỌ');
      for (final e in events) {
        if (e.eventId == query.filters.eventId) return e.eventName;
      }
      final fromRows = reportAsync.maybeWhen(
        data: (r) => r.rows.isNotEmpty ? r.rows.first.eventName : null,
        orElse: () => null,
      );
      return fromRows ?? appTr('Sự kiện ${query.filters.eventId}');
    })();

    if (_presentationMode) {
      return Scaffold(
        backgroundColor: AppColors.primaryDeep,
        body: SafeArea(
          child: reportAsync.when(
            loading: () => const Center(
              child: CircularProgressIndicator(color: AppColors.goldBright),
            ),
            error: (err, _) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      formatErrorMessage(err),
                      style: const TextStyle(color: Colors.white),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 14),
                    FilledButton(
                      onPressed: () =>
                          setState(() => _presentationMode = false),
                      child: Text(appTr('Thoát Trình Chiếu')),
                    ),
                  ],
                ),
              ),
            ),
            data: (report) => ContributionsHallPresentationView(
              report: report,
              eventTitle: activeEventTitle,
              onPageChanged: (next) => setState(() => _page = next),
              onPrintPdf: () => _printReport(query.filters, activeEventTitle),
              onExitPresentation: () =>
                  setState(() => _presentationMode = false),
            ),
          ),
        ),
      );
    }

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
        currentRoute: '/reports/contributions-list',
      ),
      body: RefreshIndicator(
        color: _primaryColor,
        onRefresh: () async {
          ref.invalidate(contributionsListReportProvider(query));
          await ref.read(contributionsListReportProvider(query).future);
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
                    title: appTr('Bảng Kê Công Đức & Đóng Góp'),
                    subtitle: activeEventTitle,
                    badges: [
                      HeritageStatusBadge(
                        label: appTr('Minh bạch công đức'),
                        tone: HeritageBadgeTone.gold,
                        icon: Icons.volunteer_activism_outlined,
                      ),
                    ],
                    actions: [
                      IconButton(
                        tooltip: appTr('Làm mới'),
                        icon: const Icon(Icons.refresh_rounded, size: 20),
                        onPressed: _isBusy
                            ? null
                            : () => ref.invalidate(
                                contributionsListReportProvider(query),
                              ),
                      ),
                      if (reportAsync.hasValue) ...[
                        IconButton(
                          tooltip: appTr('Trình Chiếu Từ Đường'),
                          icon: const Icon(
                            Icons.slideshow_outlined,
                            size: 21,
                            color: AppColors.amber,
                          ),
                          onPressed: _isBusy
                              ? null
                              : () => setState(() => _presentationMode = true),
                        ),
                        IconButton(
                          tooltip: appTr('In Bảng Tin'),
                          icon: const Icon(
                            Icons.print_outlined,
                            size: 20,
                            color: _primaryColor,
                          ),
                          onPressed: _isBusy
                              ? null
                              : () => _printReport(
                                  query.filters,
                                  activeEventTitle,
                                ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 16),
                  // 1. Thanh Bộ Lọc
                  ContributionsReportFilterBar(
                    filters: query.filters,
                    events: events,
                    branches: branchOptions,
                    isBranchScoped: session.isBranchScopedForReports,
                    managedBranchName: session.branchName,
                    onEventChanged: (val) => setState(() {
                      _filters = val == null
                          ? _filters.copyWith(clearEventId: true)
                          : _filters.copyWith(eventId: val);
                      _page = 0;
                    }),
                    onBranchChanged: (val) => setState(() {
                      _filters = val == null
                          ? _filters.copyWith(clearBranchId: true)
                          : _filters.copyWith(branchId: val);
                      _page = 0;
                    }),
                    onTypeChanged: (typeOption) => setState(() {
                      _filters = typeOption.queryValue == null
                          ? _filters.copyWith(clearType: true)
                          : _filters.copyWith(type: typeOption.queryValue);
                      _page = 0;
                    }),
                    onPickFromDate: () => _pickDate(isFrom: true),
                    onPickToDate: () => _pickDate(isFrom: false),
                    onClearFilters: () => setState(() {
                      _filters = ContributionsReportFiltersModel(
                        branchId: session.isBranchScopedForReports
                            ? session.managedBranchId
                            : null,
                      );
                      _page = 0;
                    }),
                  ),
                  const SizedBox(height: 14),

                  // 2. Thanh Xuất Excel / PDF / CSV & Trình Chiếu
                  _buildActionToolbar(
                    filters: query.filters,
                    eventTitle: activeEventTitle,
                    hasData: reportAsync.hasValue,
                    canCompareBranches:
                        session.canViewBranchContributionsReport,
                  ),
                  const SizedBox(height: 14),

                  // 3. Nội dung Tổng hợp & Bảng Kê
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
                              appTr('Đang kết xuất danh sách công đức...'),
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
                              appTr('Không thể tải danh sách đóng góp'),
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
                                contributionsListReportProvider(query),
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: _primaryColor,
                              ),
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: Text(appTr('Thử lại')),
                            ),
                          ],
                        ),
                      ),
                    ),
                    data: (report) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ContributionsReportSummaryBar(summary: report.summary),
                        const SizedBox(height: 14),
                        ContributionsListTableSection(
                          report: report,
                          onPageChanged: (nextPage) =>
                              setState(() => _page = nextPage),
                          onPageSizeChanged: (nextSize) => setState(() {
                            _size = nextSize;
                            _page = 0;
                          }),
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

  Widget _buildActionToolbar({
    required ContributionsReportFiltersModel filters,
    required String eventTitle,
    required bool hasData,
    required bool canCompareBranches,
  }) {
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
              FilledButton.icon(
                onPressed: (!hasData || _isBusy)
                    ? null
                    : () => setState(() => _presentationMode = true),
                icon: const Icon(Icons.slideshow_rounded, size: 18),
                label: Text(appTr('Trình Chiếu Từ Đường')),
                style: FilledButton.styleFrom(
                  backgroundColor: _primaryColor,
                  foregroundColor: AppColors.goldBright,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                ),
              ),
              if (canCompareBranches)
                OutlinedButton.icon(
                  onPressed: _isBusy
                      ? null
                      : () => context.pushNamed(
                          'branch-contributions-report',
                          queryParameters: {
                            if (filters.eventId != null &&
                                filters.eventId!.isNotEmpty)
                              'eventId': filters.eventId!,
                          },
                        ),
                  icon: const Icon(Icons.account_tree_outlined, size: 17),
                  label: Text(appTr('So Sánh Theo Nhánh')),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _primaryColor,
                    side: const BorderSide(color: AppColors.gold, width: 1.2),
                    backgroundColor: AppColors.goldSoft,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.sm),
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
                        ContributionsExportFormat.xlsx,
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
              OutlinedButton.icon(
                onPressed: (!hasData || _isBusy)
                    ? null
                    : () => _downloadExport(
                        ContributionsExportFormat.pdf,
                        filters,
                      ),
                icon: _activeAction == 'pdf'
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.picture_as_pdf_outlined, size: 17),
                label: Text(appTr('Xuất PDF')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _primaryColor,
                  side: BorderSide(color: _primaryColor.withValues(alpha: 0.4)),
                ),
              ),
              OutlinedButton.icon(
                onPressed: (!hasData || _isBusy)
                    ? null
                    : () => _downloadExport(
                        ContributionsExportFormat.csv,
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
                onPressed: (!hasData || _isBusy)
                    ? null
                    : () => _printReport(filters, eventTitle),
                icon: _activeAction == 'print'
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.print_outlined, size: 17),
                label: Text(appTr('In Bảng Tin')),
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
