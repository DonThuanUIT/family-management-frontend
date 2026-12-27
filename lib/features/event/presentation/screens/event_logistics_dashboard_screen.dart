import 'dart:typed_data';

import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/heritage_card.dart';
import '../../../../core/widgets/heritage_shell_scope.dart';
import '../../data/models/event_models.dart';
import '../../data/repositories/event_repository_impl.dart';
import '../providers/event_providers.dart';
import '../../../../core/theme/app_theme.dart';

import '../../../../core/l10n/app_translator.dart';

typedef SaveExportedFileCallback = Future<void> Function(
  Uint8List bytes,
  String fileName,
  String ext,
  MimeType mimeType,
);

typedef PrintLogisticsPdfCallback = Future<bool> Function(
  Uint8List bytes,
  String name,
);

/// Dashboard Hậu Cần Sự Kiện cho Ban Tổ Chức (US-42):
/// - Thẻ số liệu tổng hợp tức thời: hộ gia đình, cá nhân, cỗ mặn, cỗ chay, chỗ ngồi xe đưa đón
/// - Bộ lọc theo chi/nhánh gia đình
/// - Bảng chi tiết từng hộ & nút Xuất danh sách điểm danh / chia cỗ (.xlsx / .csv)
class EventLogisticsDashboardScreen extends ConsumerStatefulWidget {
  final String eventId;
  final bool reportMode;
  final SaveExportedFileCallback? onSaveFile;
  final PrintLogisticsPdfCallback? onPrintPdf;

  const EventLogisticsDashboardScreen({
    super.key,
    required this.eventId,
    this.reportMode = false,
    this.onSaveFile,
    this.onPrintPdf,
  });

  @override
  ConsumerState<EventLogisticsDashboardScreen> createState() =>
      _EventLogisticsDashboardScreenState();
}

class _EventLogisticsDashboardScreenState
    extends ConsumerState<EventLogisticsDashboardScreen> {
  String? _selectedBranchId;
  bool _isExporting = false;

  Future<void> _exportFile(String format, {bool print = false}) async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    final selectedBranch = _selectedBranchId;
    try {
      final repo = ref.read(eventRepositoryProvider);
      final bytes = await repo.exportEventRegistrationSummary(
        widget.eventId,
        branchId: selectedBranch,
        format: format,
      );

      final isCsv = format.toLowerCase() == 'csv';
      final ext = format.toLowerCase();
      final mimeType = ext == 'pdf'
          ? MimeType.pdf
          : isCsv
          ? MimeType.csv
          : MimeType.microsoftExcel;
      final branchSuffix = (selectedBranch != null && selectedBranch.isNotEmpty)
          ? '_$selectedBranch'
          : '';
      final fileName =
          'danh_sach_diem_danh_chia_co_${widget.eventId}$branchSuffix';

      bool completed = true;
      if (print) {
        completed = widget.onPrintPdf != null
            ? await widget.onPrintPdf!(bytes, fileName)
            : await Printing.layoutPdf(
                onLayout: (_) async => bytes,
                name: fileName,
              );
      } else if (widget.onSaveFile != null) {
        await widget.onSaveFile!(bytes, fileName, ext, mimeType);
      } else {
        final path = kIsWeb
            ? await FileSaver.instance.saveFile(
                name: fileName,
                bytes: bytes,
                fileExtension: ext,
                mimeType: mimeType,
              )
            : await FileSaver.instance.saveAs(
                name: fileName,
                bytes: bytes,
                fileExtension: ext,
                mimeType: mimeType,
              );
        completed = path != null && path.isNotEmpty;
      }

      if (mounted && completed) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              print
                  ? appTr('Đã gửi báo cáo để in.')
                  : appTr(
                      'Đã xuất danh sách điểm danh & chia cỗ ($fileName.$ext)',
                    ),
            ),
            backgroundColor: AppColors.emerald,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        final msg = _errorMessage(
          e,
          print
              ? appTr('Không thể in báo cáo.')
              : appTr('Không thể tải báo cáo về máy.'),
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  String _errorMessage(Object error, String fallback) {
    if (error is DioException) {
      switch (error.response?.statusCode) {
        case null:
          return appTr('Không thể kết nối. Vui lòng kiểm tra mạng và thử lại.');
        case 401:
          return appTr('Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.');
        case 403:
          return appTr('Bạn không có quyền xem đăng ký của sự kiện này.');
      }
    }
    return fallback;
  }

  @override
  Widget build(BuildContext context) {
    final query = (eventId: widget.eventId, branchId: _selectedBranchId);
    final summaryAsync = ref.watch(eventLogisticsSummaryProvider(query));
    final isInsideShell = HeritageShellScope.isInside(context);

    return Scaffold(
      backgroundColor: HeritageShellScope.scaffoldBackgroundColor(context),
      appBar: isInsideShell || widget.reportMode
          ? null
          : AppBar(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              title: Text(
                appTr('Tổng hợp đăng ký tham dự'),
                style: TextStyle(
                  fontFamily: AppTypography.serif,
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                ),
              ),
              actions: [
                IconButton(
                  tooltip: appTr('Cập nhật số liệu'),
                  onPressed: () =>
                      ref.invalidate(eventLogisticsSummaryProvider(query)),
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
      body: summaryAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: HeritageCard(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 48,
                    color: AppColors.danger,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _errorMessage(
                      err,
                      appTr('Không tải được số liệu đăng ký.'),
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: AppTypography.sans,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () =>
                        ref.invalidate(eventLogisticsSummaryProvider(query)),
                    icon: const Icon(Icons.refresh),
                    label: Text(appTr('Thử lại')),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        data: (summary) => RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async =>
              ref.invalidate(eventLogisticsSummaryProvider(query)),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppSpacing.pageMaxWidth,
              ),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (isInsideShell && !widget.reportMode) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton.icon(
                          onPressed: () {
                            if (context.canPop()) {
                              context.pop();
                            } else {
                              context.go('/events');
                            }
                          },
                          icon: const Icon(Icons.arrow_back_rounded, size: 18),
                          label: Text(appTr('Về danh sách sự kiện')),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.inkSecondary,
                          ),
                        ),
                        IconButton(
                          tooltip: appTr('Cập nhật số liệu'),
                          onPressed: () => ref.invalidate(
                            eventLogisticsSummaryProvider(query),
                          ),
                          icon: const Icon(
                            Icons.refresh_rounded,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (widget.reportMode)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () => ref.invalidate(
                          eventLogisticsSummaryProvider(query),
                        ),
                        icon: const Icon(Icons.refresh),
                        label: Text(appTr('Làm mới báo cáo')),
                      ),
                    ),
                  _buildHeaderCard(summary),
                  const SizedBox(height: 16),
                  _buildFilterAndExportBar(summary),
                  const SizedBox(height: 16),
                  _buildKpiGrid(summary),
                  if (widget.reportMode &&
                      summary.totalSavoryMeals + summary.totalVegetarianMeals >
                          0)
                    _mealSplit(
                      summary.totalSavoryMeals,
                      summary.totalVegetarianMeals,
                    ),
                  const SizedBox(height: 20),
                  _buildHouseholdListSection(summary),
                  const SizedBox(height: 16),
                  _buildRegisteredPeople(summary),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderCard(EventLogisticsSummaryModel summary) {
    final estimatedTables = summary.totalAttendees > 0
        ? (summary.totalAttendees / 6).ceil()
        : 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.goldBright.withAlpha(75)),
        boxShadow: AppShadows.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.analytics_outlined,
                color: AppColors.goldBright,
                size: 22,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  summary.eventName.isNotEmpty
                      ? summary.eventName
                      : appTr('Sự kiện ${summary.eventId}'),
                  style: const TextStyle(
                    fontFamily: AppTypography.serif,
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            summary.branchName != null && summary.branchName!.isNotEmpty
                ? appTrArgs('Đang xem: {branch}', {
                    'branch': summary.branchName.toString(),
                  })
                : appTr('Đang xem tất cả các nhánh'),
            style: const TextStyle(
              fontFamily: AppTypography.sans,
              color: AppColors.goldSoft,
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withAlpha(50),
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  border: Border.all(color: AppColors.goldBright.withAlpha(80)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.table_restaurant_outlined,
                      size: 14,
                      color: AppColors.goldBright,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        appTrArgs('Dự kiến cần {count} mâm, mỗi mâm 6 người.', {
                          'count': estimatedTables.toString(),
                        }),
                        style: AppTypography.mono(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withAlpha(50),
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  border: Border.all(color: AppColors.goldBright.withAlpha(80)),
                ),
                child: Text(
                  appTr(
                    'Mặn: ${summary.totalSavoryMeals} • Chay: ${summary.totalVegetarianMeals}',
                  ),
                  style: AppTypography.mono(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.goldBright,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterAndExportBar(EventLogisticsSummaryModel summary) {
    return HeritageCard(
      padding: const EdgeInsets.all(14),
      borderRadius: AppRadius.lg,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isNarrow = constraints.maxWidth < 520;
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              SizedBox(
                width: isNarrow ? constraints.maxWidth : 280,
                child: DropdownButtonFormField<String?>(
                  menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
                  borderRadius: AppTheme.dropdownBorderRadius,
                  dropdownColor: AppColors.surface,
                  style: AppTheme.dropdownTextStyle,
                  icon: AppTheme.dropdownIcon,
                  key: const Key('logistics_branch_filter'),
                  initialValue: _selectedBranchId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: appTr('Lọc theo nhánh gia đình'),
                    prefixIcon: const Icon(
                      Icons.account_tree_outlined,
                      size: 18,
                      color: AppColors.inkMuted,
                    ),
                    filled: true,
                    fillColor: AppColors.surfaceSubtle,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                  ),
                  items: [
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text(
                        appTr('Tất cả chi nhánh'),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ...summary.availableBranches.map(
                      (branch) => DropdownMenuItem<String?>(
                        value: branch.branchId,
                        child: Text(
                          branch.branchName,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: _isExporting
                      ? null
                      : (value) {
                          setState(() => _selectedBranchId = value);
                        },
                ),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ElevatedButton.icon(
                    key: const Key('export_logistics_excel_button'),
                    onPressed: _isExporting ? null : () => _exportFile('xlsx'),
                    icon: _isExporting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.download_rounded, size: 18),
                    label: Text(appTr('Tải danh sách điểm danh và suất ăn')),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.emerald,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 13,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                    ),
                  ),
                  if (widget.reportMode) ...[
                    OutlinedButton.icon(
                      key: const Key('export_logistics_pdf_button'),
                      onPressed: _isExporting ? null : () => _exportFile('pdf'),
                      icon: const Icon(Icons.picture_as_pdf_outlined),
                      label: const Text('PDF'),
                    ),
                    OutlinedButton.icon(
                      key: const Key('print_logistics_pdf_button'),
                      onPressed: _isExporting
                          ? null
                          : () => _exportFile('pdf', print: true),
                      icon: const Icon(Icons.print_outlined),
                      label: Text(appTr('In báo cáo')),
                    ),
                  ],
                  OutlinedButton.icon(
                    key: const Key('export_logistics_csv_button'),
                    onPressed: _isExporting ? null : () => _exportFile('csv'),
                    icon: const Icon(Icons.table_view_outlined, size: 17),
                    label: const Text('CSV'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 13,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _mealSplit(int savory, int vegetarian) {
    final total = savory + vegetarian;
    final label = appTr(
      'Suất ăn đã đăng ký · Mặn: $savory · Chay: $vegetarian',
    );
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Tooltip(
        message: label,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Row(
              children: [
                if (savory > 0)
                  Expanded(
                    flex: savory,
                    child: const ColoredBox(
                      color: AppColors.primary,
                      child: SizedBox(height: 10),
                    ),
                  ),
                if (vegetarian > 0)
                  Expanded(
                    flex: vegetarian,
                    child: const ColoredBox(
                      color: AppColors.emerald,
                      child: SizedBox(height: 10),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 16,
              children: [
                for (final item in [
                  (appTr('Mặn'), savory, AppColors.primary),
                  ('Chay', vegetarian, AppColors.emerald),
                ])
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.circle, color: item.$3, size: 12),
                      Text(' ${item.$1} ${(100 * item.$2 / total).round()}%'),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKpiGrid(EventLogisticsSummaryModel summary) {
    final cards = [
      _KpiItem(
        key: const Key('kpi_total_registrations'),
        label: appTr('Số gia đình đăng ký'),
        value: summary.totalRegistrations.toString(),
        icon: Icons.family_restroom_rounded,
        color: AppColors.primary,
      ),
      _KpiItem(
        key: const Key('kpi_total_attendees'),
        label: appTr('Tổng số người'),
        value: summary.totalAttendees.toString(),
        icon: Icons.groups_rounded,
        color: AppColors.tealLedger,
      ),
      _KpiItem(
        key: const Key('kpi_total_savory_meals'),
        label: appTr('Suất ăn mặn'),
        value: summary.totalSavoryMeals.toString(),
        icon: Icons.restaurant_rounded,
        color: AppColors.amber,
      ),
      _KpiItem(
        key: const Key('kpi_total_vegetarian_meals'),
        label: appTr('Suất ăn chay'),
        value: summary.totalVegetarianMeals.toString(),
        icon: Icons.eco_rounded,
        color: AppColors.emerald,
      ),
      _KpiItem(
        key: const Key('kpi_total_shuttle_seats'),
        label: appTr('Số chỗ cần trên xe'),
        value: summary.totalShuttleSeats.toString(),
        icon: Icons.directions_bus_rounded,
        color: AppColors.goldText,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final crossAxisCount = width >= 960
            ? 5
            : width >= 640
            ? 3
            : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.55,
          ),
          itemCount: cards.length,
          itemBuilder: (_, index) => _KpiCard(item: cards[index]),
        );
      },
    );
  }

  Widget _buildRegisteredPeople(EventLogisticsSummaryModel summary) {
    return HeritageCard(
      padding: const EdgeInsets.all(20),
      child: Material(
        color: AppColors.surface,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              appTr('Danh sách người đăng ký tham gia'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              appTr(
                'Mỗi gia đình đăng ký một lần. Số người đăng ký có thể khác với số người thực tế đến dự.',
              ),
            ),
            if (summary.registrations.isEmpty)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text(appTr('Chưa có người đăng ký.')),
              ),
            for (final item in summary.registrations)
              ExpansionTile(
                key: ValueKey('attendees_${item.registrationId}'),
                tilePadding: EdgeInsets.zero,
                title: Text(
                  appTr(
                    '${item.representativeName} — ${item.totalAttendees} người',
                  ),
                ),
                subtitle: Text(item.branchName ?? appTr('Chưa có nhánh')),
                children: [
                  for (final member in item.attendingMembers)
                    ListTile(
                      title: Text(member.fullName),
                      subtitle: Text(member.memberId),
                      dense: true,
                    ),
                  if (item.unnamedAttendees > 0)
                    ListTile(
                      title: Text(
                        appTrArgs('{count} người chưa có họ tên', {
                          'count': item.unnamedAttendees.toString(),
                        }),
                      ),
                      dense: true,
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHouseholdListSection(EventLogisticsSummaryModel summary) {
    final dateFmt = DateFormat('dd/MM/yyyy HH:mm');
    return HeritageCard(
      padding: const EdgeInsets.all(20),
      borderRadius: AppRadius.lg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.list_alt_rounded,
                color: AppColors.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  appTr(
                    'Chi tiết hộ đăng ký (${summary.registrations.length} hộ)',
                  ),
                  style: const TextStyle(
                    fontFamily: AppTypography.serif,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (summary.registrations.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text(
                  appTr('Chưa có gia đình nào đăng ký trong nhánh này.'),
                  style: TextStyle(
                    fontFamily: AppTypography.sans,
                    color: AppColors.inkMuted,
                  ),
                ),
              ),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(
                  AppColors.surfaceSubtle,
                ),
                headingTextStyle: const TextStyle(
                  fontFamily: AppTypography.sans,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkSecondary,
                ),
                columns: [
                  DataColumn(label: Text(appTr('Đại diện hộ'))),
                  DataColumn(label: Text(appTr('Chi / Nhánh'))),
                  DataColumn(label: Text(appTr('Số người')), numeric: true),
                  DataColumn(label: Text(appTr('Suất mặn')), numeric: true),
                  DataColumn(label: Text(appTr('Suất chay')), numeric: true),
                  DataColumn(label: Text(appTr('Chỗ xe')), numeric: true),
                  DataColumn(label: Text(appTr('Ghi chú ăn uống'))),
                  DataColumn(label: Text(appTr('Phương tiện'))),
                  DataColumn(label: Text(appTr('Thời gian ĐK'))),
                ],
                rows: summary.registrations.map((item) {
                  return DataRow(
                    cells: [
                      DataCell(
                        Text(
                          item.representativeName,
                          style: const TextStyle(
                            fontFamily: AppTypography.sans,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                      DataCell(Text(item.branchName ?? '-')),
                      DataCell(
                        Text(
                          '${item.totalAttendees}',
                          style: AppTypography.mono(fontSize: 13),
                        ),
                      ),
                      DataCell(
                        Text(
                          '${item.savoryMeals}',
                          style: AppTypography.mono(fontSize: 13),
                        ),
                      ),
                      DataCell(
                        Text(
                          '${item.vegetarianMeals}',
                          style: AppTypography.mono(fontSize: 13),
                        ),
                      ),
                      DataCell(
                        Text(
                          '${item.shuttleSeats}',
                          style: AppTypography.mono(fontSize: 13),
                        ),
                      ),
                      DataCell(
                        Text(
                          (item.dietaryRequirements?.isNotEmpty ?? false)
                              ? item.dietaryRequirements!
                              : '-',
                        ),
                      ),
                      DataCell(
                        Text(
                          (item.transportationNotes?.isNotEmpty ?? false)
                              ? item.transportationNotes!
                              : '-',
                        ),
                      ),
                      DataCell(
                        Text(
                          item.registrationDate != null
                              ? dateFmt.format(item.registrationDate!.toLocal())
                              : '-',
                          style: AppTypography.mono(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.inkSecondary,
                          ),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }
}

class _KpiItem {
  final Key key;
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _KpiItem({
    required this.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
}

class _KpiCard extends StatelessWidget {
  final _KpiItem item;

  const _KpiCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      key: item.key,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: item.color, width: 3)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: item.color.withAlpha(24),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(item.icon, size: 18, color: item.color),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                item.value,
                style: AppTypography.mono(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: item.color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
