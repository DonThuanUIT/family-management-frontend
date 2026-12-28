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
import '../../../shared/presentation/widgets/heritage_nav_bar.dart';
import '../../data/models/financial_vouchers_report_models.dart';
import '../../data/repositories/financial_vouchers_report_repository_impl.dart';
import '../providers/financial_vouchers_report_providers.dart';
import '../widgets/financial_vouchers_filter_bar.dart';
import '../widgets/financial_vouchers_ledger_section.dart';
import '../widgets/financial_vouchers_summary_section.dart';

import '../../../../core/l10n/app_translator.dart';

typedef SaveFinancialVouchersFileCallback = Future<void> Function(
  Uint8List bytes,
  String fileName,
  String ext,
  MimeType mimeType,
);

typedef PrintFinancialVouchersPdfCallback = Future<void> Function(
  Uint8List pdfBytes,
  String jobName,
);

/// Màn hình Báo Cáo Chứng Từ Tài Chính Sự Kiện (US-70):
/// - Tổng hợp 3 loại chứng từ (Phiếu tạm ứng, Phiếu thu công đức, Phiếu chi quyết toán)
/// - Kiểm tra cân đối thu — chi khớp báo cáo minh bạch sự kiện
/// - Lọc theo loại chứng từ, tìm kiếm nhanh, phân trang, xem hóa đơn đính kèm
/// - Kết xuất Excel / PDF / CSV và In bảng kê
class FinancialVouchersReportScreen extends ConsumerStatefulWidget {
  final String? initialEventId;
  final String? initialVoucherType;
  final SaveFinancialVouchersFileCallback? onSaveFile;
  final PrintFinancialVouchersPdfCallback? onPrintPdf;

  const FinancialVouchersReportScreen({
    super.key,
    this.initialEventId,
    this.initialVoucherType,
    this.onSaveFile,
    this.onPrintPdf,
  });

  @override
  ConsumerState<FinancialVouchersReportScreen> createState() =>
      _FinancialVouchersReportScreenState();
}

class _FinancialVouchersReportScreenState
    extends ConsumerState<FinancialVouchersReportScreen> {
  static const Color _primaryColor = AppColors.primary;
  static const Color _bgColor = AppColors.canvas;
  static const Color _subtextColor = AppColors.inkSecondary;

  PreferredSizeWidget _buildStandaloneAppBar(
    BuildContext context, {
    String fallbackRoute = '/contributions',
  }) {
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
            context.go(fallbackRoute);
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

  late String? _selectedEventId;
  late FinancialVoucherTypeFilter _selectedType;
  final TextEditingController _searchController = TextEditingController();
  int _page = 0;
  int _size = 50;
  String? _activeAction;

  bool get _isBusy => _activeAction != null;

  @override
  void initState() {
    super.initState();
    _selectedEventId = widget.initialEventId?.trim().isNotEmpty == true
        ? widget.initialEventId!.trim()
        : null;
    _selectedType = FinancialVoucherTypeFilter.fromCode(
      widget.initialVoucherType,
    );
    Future.microtask(() {
      if (!mounted) return;
      final session = ref.read(dualRbacSessionProvider);
      if (session.canViewFinancialVouchersReport) {
        ref.read(eventListProvider.notifier).loadEvents();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _safeBaseFileName(String eventId, FinancialVoucherTypeFilter type) {
    final safeEvent = eventId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final typeSuffix = type.queryValue == null
        ? 'tat_ca'
        : type.queryValue!.toLowerCase();
    return 'chung_tu_${safeEvent}_$typeSuffix';
  }

  Future<void> _downloadExport(
    FinancialVoucherExportFormat format,
    String eventId,
  ) async {
    if (_isBusy) return;
    setState(() => _activeAction = format.queryValue);
    try {
      final repo = ref.read(financialVouchersReportRepositoryProvider);
      final bytes = await repo.exportFinancialVouchers(
        eventId: eventId,
        voucherType: _selectedType.queryValue,
        format: format.queryValue,
      );
      final fileName = _safeBaseFileName(eventId, _selectedType);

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
              'Đã xuất bảng kê chứng từ ${format.label} ($fileName.${format.fileExtension})',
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

  Future<void> _printReport(String eventId, String eventTitle) async {
    if (_isBusy) return;
    setState(() => _activeAction = 'print');
    try {
      final repo = ref.read(financialVouchersReportRepositoryProvider);
      final pdfBytes = await repo.exportFinancialVouchers(
        eventId: eventId,
        voucherType: _selectedType.queryValue,
        format: FinancialVoucherExportFormat.pdf.queryValue,
      );
      final jobName = 'Bao cao chung tu - $eventTitle';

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

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(dualRbacSessionProvider);
    final eventState = ref.watch(eventListProvider);
    final events = eventState.events;

    if ((_selectedEventId == null || _selectedEventId!.isEmpty) &&
        events.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_selectedEventId == null || _selectedEventId!.isEmpty) {
          setState(() => _selectedEventId = events.first.eventId);
        }
      });
    }

    if (!session.canViewFinancialVouchersReport) {
      final fallbackEventId = _selectedEventId ?? events.firstOrNull?.eventId;
      return Scaffold(
        backgroundColor: HeritageShellScope.scaffoldBackgroundColor(
          context,
          _bgColor,
        ),
        appBar: HeritageShellScope.appBarOrNull(
          context,
          _buildStandaloneAppBar(context, fallbackRoute: '/events'),
        ),
        bottomNavigationBar: const HeritageBottomNavBar(
          currentRoute: '/reports/financial-vouchers',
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
                    title: appTr('Báo Cáo Chứng Từ Tài Chính'),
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
                            'Phạm Vi Dành Cho Trưởng Tộc, Trưởng Chi & Quản Trị',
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
                            'Bảng kê chi tiết từng phiếu tạm ứng và chứng từ quyết toán chỉ dành cho người phụ trách tài chính sự kiện. Thành viên có thể theo dõi tổng thu chi công khai ở Báo Cáo Minh Bạch.',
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
                            if (fallbackEventId != null &&
                                fallbackEventId.isNotEmpty) {
                              context.push(
                                '/events/$fallbackEventId/transparency-report',
                              );
                            } else {
                              context.go('/events');
                            }
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: _primaryColor,
                          ),
                          icon: const Icon(Icons.summarize_outlined, size: 18),
                          label: Text(
                            fallbackEventId != null &&
                                    fallbackEventId.isNotEmpty
                                ? appTr('Xem Báo Cáo Minh Bạch')
                                : appTr('Xem Danh Sách Sự Kiện'),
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

    final activeEventId = _selectedEventId?.trim();
    final hasEvent = activeEventId != null && activeEventId.isNotEmpty;
    final query = hasEvent
        ? FinancialVouchersQuery(
            eventId: activeEventId,
            voucherType: _selectedType.queryValue,
            page: _page,
            size: _size,
          )
        : null;
    final reportAsync = query == null
        ? null
        : ref.watch(financialVouchersReportProvider(query));

    final matchedEvent = hasEvent
        ? events.where((e) => e.eventId == activeEventId).firstOrNull
        : null;
    final eventTitle =
        matchedEvent?.eventName ??
        reportAsync?.maybeWhen(
          data: (r) => r.event.eventName,
          orElse: () => null,
        ) ??
        (hasEvent ? appTr('Sự kiện $activeEventId') : appTr('Chọn sự kiện'));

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
        currentRoute: '/reports/financial-vouchers',
      ),
      body: RefreshIndicator(
        color: _primaryColor,
        onRefresh: () async {
          if (query == null) {
            await ref.read(eventListProvider.notifier).loadEvents();
            return;
          }
          ref.invalidate(financialVouchersReportProvider(query));
          await ref.read(financialVouchersReportProvider(query).future);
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
                    title: appTr('Báo Cáo Chứng Từ Tài Chính'),
                    subtitle: eventTitle,
                    badges: [
                      HeritageStatusBadge(
                        label: appTr('Đối chiếu từng hóa đơn'),
                        tone: HeritageBadgeTone.gold,
                        icon: Icons.receipt_long_outlined,
                      ),
                    ],
                    actions: [
                      if (query != null)
                        IconButton(
                          tooltip: appTr('Làm mới'),
                          icon: const Icon(Icons.refresh_rounded, size: 20),
                          onPressed: _isBusy
                              ? null
                              : () => ref.invalidate(
                                  financialVouchersReportProvider(query),
                                ),
                        ),
                      if (query != null && reportAsync?.hasValue == true)
                        IconButton(
                          tooltip: appTr('In Bảng Kê PDF'),
                          icon: const Icon(
                            Icons.print_outlined,
                            size: 20,
                            color: _primaryColor,
                          ),
                          onPressed: _isBusy
                              ? null
                              : () => _printReport(query.eventId, eventTitle),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  FinancialVouchersFilterBar(
                    selectedEventId: activeEventId,
                    fallbackEventName: reportAsync?.maybeWhen(
                      data: (r) => r.event.eventName,
                      orElse: () => null,
                    ),
                    events: events,
                    selectedType: _selectedType,
                    searchController: _searchController,
                    onEventChanged: (val) => setState(() {
                      _selectedEventId = val;
                      _page = 0;
                    }),
                    onTypeChanged: (nextType) => setState(() {
                      _selectedType = nextType;
                      _page = 0;
                    }),
                    onSearchChanged: (_) => setState(() {}),
                    onClearFilters: () => setState(() {
                      _selectedType = FinancialVoucherTypeFilter.all;
                      _searchController.clear();
                      _page = 0;
                    }),
                  ),
                  const SizedBox(height: 14),

                  _buildActionToolbar(
                    eventId: activeEventId,
                    eventTitle: eventTitle,
                    hasData: reportAsync?.hasValue == true,
                  ),
                  const SizedBox(height: 14),

                  if (query == null || reportAsync == null)
                    _buildNoEventCard(isLoading: eventState.isLoading)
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
                                  'Đang tổng hợp bảng kê chứng từ sự kiện...',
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
                                  'Không thể tải báo cáo chứng từ tài chính',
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
                                  financialVouchersReportProvider(query),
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
                          FinancialVouchersSummarySection(
                            summary: report.summary,
                            activeType: _selectedType,
                            onSelectType: (nextType) => setState(() {
                              _selectedType = nextType;
                              _page = 0;
                            }),
                          ),
                          const SizedBox(height: 16),
                          FinancialVouchersLedgerSection(
                            report: report,
                            searchQuery: _searchController.text,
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

  Widget _buildNoEventCard({required bool isLoading}) {
    if (isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: _primaryColor,
          ),
        ),
      );
    }
    return HeritageCard(
      padding: const EdgeInsets.all(28),
      borderRadius: AppRadius.lg,
      borderColor: AppColors.gold.withValues(alpha: 0.45),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.event_note_outlined, size: 42, color: _primaryColor),
          SizedBox(height: 10),
          Text(
            appTr('Chưa có sự kiện nào để lập báo cáo chứng từ'),
            style: TextStyle(
              fontFamily: AppTypography.serif,
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppColors.ink,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 4),
          Text(
            appTr(
              'Vui lòng tạo hoặc chọn một sự kiện dòng họ để xem bảng kê tạm ứng, thu công đức và chi quyết toán.',
            ),
            style: TextStyle(
              fontFamily: AppTypography.sans,
              fontSize: 12.5,
              color: _subtextColor,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildActionToolbar({
    required String? eventId,
    required String eventTitle,
    required bool hasData,
  }) {
    final canExport =
        hasData && !_isBusy && eventId != null && eventId.isNotEmpty;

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
                      appTr('Kết xuất & Đối chiếu bảng kê'),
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
              if (eventId != null && eventId.isNotEmpty)
                OutlinedButton.icon(
                  onPressed: _isBusy
                      ? null
                      : () => context.push(
                          '/events/$eventId/transparency-report',
                        ),
                  icon: const Icon(Icons.summarize_outlined, size: 17),
                  label: Text(appTr('Đối Chiếu Thu Chi')),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.amber,
                    side: const BorderSide(color: AppColors.gold, width: 1.2),
                    backgroundColor: AppColors.goldSoft,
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
                        FinancialVoucherExportFormat.xlsx,
                        eventId,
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
                        FinancialVoucherExportFormat.pdf,
                        eventId,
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
                        FinancialVoucherExportFormat.csv,
                        eventId,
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
                    : () => _printReport(eventId, eventTitle),
                icon: _activeAction == 'print'
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.print_outlined, size: 17),
                label: Text(appTr('In Bảng Kê')),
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
