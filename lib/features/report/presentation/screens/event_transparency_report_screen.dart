import 'dart:typed_data';

import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:printing/printing.dart';

import '../../../../core/widgets/error_message_box.dart';
import '../../data/models/event_transparency_report_models.dart';
import '../../data/repositories/event_transparency_repository_impl.dart';
import '../providers/event_transparency_providers.dart';
import '../widgets/actual_expense_list_section.dart';
import '../widgets/financial_balance_summary_card.dart';
import '../widgets/revenue_breakdown_card.dart';
import '../widgets/transparency_hero_banner.dart';
import '../widgets/transparency_seal_card.dart';

typedef SaveTransparencyFileCallback = Future<void> Function(
  Uint8List bytes,
  String fileName,
  String ext,
  MimeType mimeType,
);

typedef PrintTransparencyPdfCallback = Future<void> Function(
  Uint8List pdfBytes,
  String jobName,
);

/// Trang Báo Cáo Thu Chi Minh Bạch Sau Sự Kiện dành cho toàn thể con cháu (Read-Only - US-14).
class EventTransparencyReportScreen extends ConsumerStatefulWidget {
  final String eventId;
  final SaveTransparencyFileCallback? onSaveFile;
  final PrintTransparencyPdfCallback? onPrintPdf;

  const EventTransparencyReportScreen({
    super.key,
    required this.eventId,
    this.onSaveFile,
    this.onPrintPdf,
  });

  @override
  ConsumerState<EventTransparencyReportScreen> createState() =>
      _EventTransparencyReportScreenState();
}

class _EventTransparencyReportScreenState
    extends ConsumerState<EventTransparencyReportScreen> {
  static const Color _primaryColor = Color(0xFF7A1518);
  static const Color _bgColor = Color(0xFFFAF9F5);
  static const Color _subtextColor = Color(0xFF6B584E);

  String? _activeAction;

  bool get _isBusy => _activeAction != null;

  String _safeBaseFileName() {
    final safeId = widget.eventId.trim().replaceAll(
      RegExp(r'[^a-zA-Z0-9_-]'),
      '_',
    );
    return 'bao_cao_thu_chi_${safeId.isEmpty ? 'su_kien' : safeId}';
  }

  Future<void> _downloadReport(TransparencyExportFormat format) async {
    if (_isBusy) return;
    setState(() => _activeAction = format.queryValue);
    try {
      final repo = ref.read(eventTransparencyRepositoryProvider);
      final bytes = await repo.exportTransparencyReport(
        widget.eventId,
        format: format.queryValue,
      );
      final fileName = _safeBaseFileName();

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
            'Đã tải bản báo cáo ${format.label} ($fileName.${format.fileExtension})',
          ),
          backgroundColor: const Color(0xFF2E8B43),
        ),
      );
    } catch (err) {
      if (!mounted) return;
      await showErrorMessageBox(
        context: context,
        title: 'Không Thể Tải Báo Cáo',
        error: err,
      );
    } finally {
      if (mounted) {
        setState(() => _activeAction = null);
      }
    }
  }

  Future<void> _printReport(String eventName) async {
    if (_isBusy) return;
    setState(() => _activeAction = 'print');
    try {
      final repo = ref.read(eventTransparencyRepositoryProvider);
      final pdfBytes = await repo.exportTransparencyReport(
        widget.eventId,
        format: TransparencyExportFormat.pdf.queryValue,
      );
      final jobName = 'Bao cao thu chi - $eventName';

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
    final reportAsync = ref.watch(
      eventTransparencyReportProvider(widget.eventId),
    );
    final currentEventName = reportAsync.maybeWhen(
      data: (r) => r.eventName,
      orElse: () => 'Sự kiện dòng họ',
    );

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
              context.go('/events');
            }
          },
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Báo Cáo Thu Chi Minh Bạch',
              style: TextStyle(
                fontFamily: 'Be Vietnam Pro',
                fontSize: 15.5,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1F1610),
              ),
            ),
            reportAsync.when(
              data: (report) => Text(
                report.eventName,
                style: const TextStyle(
                  fontFamily: 'Be Vietnam Pro',
                  fontSize: 11.5,
                  color: _subtextColor,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              loading: () => const Text(
                'Đang tổng hợp số liệu...',
                style: TextStyle(fontSize: 11.5, color: _subtextColor),
              ),
              error: (_, _) => const Text(
                'Chế độ chỉ đọc',
                style: TextStyle(fontSize: 11.5, color: Color(0xFFBA1A1A)),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Làm mới số liệu',
            icon: const Icon(
              Icons.refresh_rounded,
              size: 20,
              color: _subtextColor,
            ),
            onPressed: _isBusy
                ? null
                : () => ref.invalidate(
                    eventTransparencyReportProvider(widget.eventId),
                  ),
          ),
          if (reportAsync.hasValue) ...[
            IconButton(
              tooltip: 'In bản báo cáo',
              icon: _activeAction == 'print'
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: _primaryColor,
                      ),
                    )
                  : const Icon(
                      Icons.print_outlined,
                      size: 20,
                      color: _primaryColor,
                    ),
              onPressed: _isBusy ? null : () => _printReport(currentEventName),
            ),
            PopupMenuButton<TransparencyExportFormat>(
              tooltip: 'Tải bản báo cáo',
              enabled: !_isBusy,
              icon: const Icon(
                Icons.download_rounded,
                size: 20,
                color: _primaryColor,
              ),
              onSelected: _downloadReport,
              itemBuilder: (context) => [
                for (final fmt in TransparencyExportFormat.values)
                  PopupMenuItem(
                    value: fmt,
                    child: Row(
                      children: [
                        Icon(
                          fmt == TransparencyExportFormat.pdf
                              ? Icons.picture_as_pdf_outlined
                              : (fmt == TransparencyExportFormat.xlsx
                                    ? Icons.table_chart_outlined
                                    : Icons.description_outlined),
                          size: 18,
                          color: _primaryColor,
                        ),
                        const SizedBox(width: 10),
                        Text('Tải ${fmt.label}'),
                      ],
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(width: 4),
        ],
      ),
      body: reportAsync.when(
        loading: () => const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(strokeWidth: 2.5, color: _primaryColor),
              SizedBox(height: 12),
              Text(
                'Đang tải báo cáo thu chi minh bạch...',
                style: TextStyle(
                  fontFamily: 'Be Vietnam Pro',
                  fontSize: 13,
                  color: _subtextColor,
                ),
              ),
            ],
          ),
        ),
        error: (err, _) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Padding(
              padding: const EdgeInsets.all(24),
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
                      size: 44,
                      color: Color(0xFFBA1A1A),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Không thể tải báo cáo minh bạch',
                      style: TextStyle(
                        fontFamily: 'Merriweather',
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1F1610),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      formatErrorMessage(err),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Be Vietnam Pro',
                        fontSize: 13,
                        color: _subtextColor,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () => ref.invalidate(
                        eventTransparencyReportProvider(widget.eventId),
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
          ),
        ),
        data: (report) => RefreshIndicator(
          color: _primaryColor,
          onRefresh: () async {
            ref.invalidate(eventTransparencyReportProvider(widget.eventId));
            await ref.read(
              eventTransparencyReportProvider(widget.eventId).future,
            );
          },
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isDesktop = constraints.maxWidth >= 960;
              final actionCard = _ReportExportActionCard(
                activeAction: _activeAction,
                onDownloadPdf: () =>
                    _downloadReport(TransparencyExportFormat.pdf),
                onDownloadExcel: () =>
                    _downloadReport(TransparencyExportFormat.xlsx),
                onDownloadCsv: () =>
                    _downloadReport(TransparencyExportFormat.csv),
                onPrint: () => _printReport(report.eventName),
              );

              if (isDesktop) {
                return SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1160),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 6,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    TransparencyHeroBanner(report: report),
                                    const SizedBox(height: 16),
                                    FinancialBalanceSummaryCard(report: report),
                                    const SizedBox(height: 16),
                                    RevenueBreakdownCard(report: report),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                flex: 5,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    InKindSummaryCard(report: report),
                                    const SizedBox(height: 16),
                                    TransparencySealCard(report: report),
                                    const SizedBox(height: 16),
                                    actionCard,
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          ActualExpenseListSection(report: report),
                          const SizedBox(height: 28),
                        ],
                      ),
                    ),
                  ),
                );
              }

              return SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TransparencyHeroBanner(report: report),
                    const SizedBox(height: 14),
                    FinancialBalanceSummaryCard(report: report),
                    const SizedBox(height: 14),
                    InKindSummaryCard(report: report),
                    const SizedBox(height: 14),
                    RevenueBreakdownCard(report: report),
                    const SizedBox(height: 14),
                    ActualExpenseListSection(report: report),
                    const SizedBox(height: 14),
                    TransparencySealCard(report: report),
                    const SizedBox(height: 14),
                    actionCard,
                    const SizedBox(height: 24),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ReportExportActionCard extends StatelessWidget {
  final String? activeAction;
  final VoidCallback onDownloadPdf;
  final VoidCallback onDownloadExcel;
  final VoidCallback onDownloadCsv;
  final VoidCallback onPrint;

  const _ReportExportActionCard({
    required this.activeAction,
    required this.onDownloadPdf,
    required this.onDownloadExcel,
    required this.onDownloadCsv,
    required this.onPrint,
  });

  static const Color _primaryColor = Color(0xFF7A1518);

  bool get _isBusy => activeAction != null;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE8DFD8)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(6),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(Icons.print_rounded, size: 18, color: _primaryColor),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Tải & In Bản Báo Cáo',
                  style: TextStyle(
                    fontFamily: 'Be Vietnam Pro',
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1F1610),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Lưu bản đối chiếu thu chi hoặc in trực tiếp để niêm yết tại Từ Đường.',
            style: TextStyle(
              fontFamily: 'Be Vietnam Pro',
              fontSize: 11.5,
              color: Color(0xFF6B584E),
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: _isBusy ? null : onDownloadPdf,
            icon: activeAction == 'pdf'
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.picture_as_pdf_outlined, size: 18),
            label: Text(
              activeAction == 'pdf'
                  ? 'Đang tạo bản PDF...'
                  : 'Tải Bản Báo Cáo PDF',
              style: const TextStyle(
                fontFamily: 'Be Vietnam Pro',
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 13),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _isBusy ? null : onPrint,
            icon: activeAction == 'print'
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: _primaryColor,
                    ),
                  )
                : const Icon(Icons.print_outlined, size: 18),
            label: Text(
              activeAction == 'print'
                  ? 'Đang chuẩn bị bản in...'
                  : 'In Bản Báo Cáo',
              style: const TextStyle(
                fontFamily: 'Be Vietnam Pro',
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: _primaryColor,
              side: const BorderSide(color: _primaryColor),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isBusy ? null : onDownloadExcel,
                  icon: activeAction == 'xlsx'
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.table_chart_outlined, size: 16),
                  label: const Text(
                    'Xuất Excel',
                    style: TextStyle(
                      fontFamily: 'Be Vietnam Pro',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF1F6E33),
                    side: const BorderSide(color: Color(0xFFB7DFC0)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isBusy ? null : onDownloadCsv,
                  icon: activeAction == 'csv'
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.description_outlined, size: 16),
                  label: const Text(
                    'Xuất CSV',
                    style: TextStyle(
                      fontFamily: 'Be Vietnam Pro',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF4A3B32),
                    side: const BorderSide(color: Color(0xFFD9CFC5)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
