import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/security/rbac_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/heritage_shell_scope.dart';
import '../providers/overdue_advance_providers.dart';
import '../widgets/overdue_advance_card.dart';

import '../../../../core/l10n/app_translator.dart';

/// Màn hình theo dõi các khoản tạm ứng quá hạn nộp chứng từ dành cho BTC và Thủ quỹ (US-48).
class OverdueAdvanceVouchersScreen extends ConsumerStatefulWidget {
  final String? eventId;
  final String? eventName;
  final bool isClosed;

  const OverdueAdvanceVouchersScreen({
    super.key,
    this.eventId,
    this.eventName,
    this.isClosed = false,
  });

  @override
  ConsumerState<OverdueAdvanceVouchersScreen> createState() =>
      _OverdueAdvanceVouchersScreenState();
}

class _OverdueAdvanceVouchersScreenState
    extends ConsumerState<OverdueAdvanceVouchersScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    ref
        .read(overdueAdvanceListProvider(widget.eventId).notifier)
        .setSearchQuery(value);
  }

  Future<void> _manualScan() async {
    try {
      final summary = await ref
          .read(overdueAdvanceListProvider(widget.eventId).notifier)
          .scanOverdue();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              appTr(
                'Quét hoàn tất: ${summary.scannedCount} phiếu được rà soát, ${summary.overdueTransitionedCount} phiếu chuyển sang quá hạn, ${summary.notificationsSentCount} thông báo đã phát.',
              ),
            ),
            backgroundColor: const Color(0xFF047857),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              appTr('Không thể quét phiếu quá hạn. Vui lòng thử lại sau.'),
            ),
            backgroundColor: const Color(0xFFBA1A1A),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(dualRbacSessionProvider);
    final canScan = session.canTriggerManualOverdueScan(
      isClosed: widget.isClosed,
    );

    final state = ref.watch(overdueAdvanceListProvider(widget.eventId));
    final isInsideShell = HeritageShellScope.isInside(context);

    final scanAction = canScan
        ? IconButton(
            key: const Key('manual_scan_button'),
            tooltip: appTr('Quét phiếu quá hạn thủ công'),
            onPressed: state.isScanning ? null : _manualScan,
            icon: state.isScanning
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.radar_outlined, color: AppColors.primary),
          )
        : null;
    final refreshAction = IconButton(
      tooltip: appTr('Làm mới'),
      onPressed: () {
        ref
            .read(overdueAdvanceListProvider(widget.eventId).notifier)
            .loadOverdueVouchers(showLoading: true);
      },
      icon: const Icon(Icons.refresh, color: AppColors.inkSecondary),
    );

    return Scaffold(
      backgroundColor: HeritageShellScope.scaffoldBackgroundColor(context),
      appBar: isInsideShell
          ? null
          : AppBar(
              backgroundColor: AppColors.surface,
              elevation: 0.5,
              leading: IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios_new,
                  size: 18,
                  color: AppColors.ink,
                ),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    appTr('Theo Dõi Tạm Ứng Quá Hạn'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.ink,
                    ),
                  ),
                  Text(
                    widget.eventName != null && widget.eventName!.isNotEmpty
                        ? widget.eventName!
                        : appTr('Nhắc nộp hóa đơn & hoàn ứng'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                ],
              ),
              actions: [?scanAction, refreshAction, const SizedBox(width: 6)],
            ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isDesktop = constraints.maxWidth >= 900;
          final compactKpi = constraints.maxWidth < 680;
          return Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: isDesktop ? 960 : double.infinity,
              ),
              child: Column(
                children: [
                  if (isInsideShell)
                    Container(
                      margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                        boxShadow: AppShadows.cardShadow,
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            tooltip: appTr('Quay lại'),
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(
                              Icons.arrow_back_ios_new,
                              size: 18,
                              color: AppColors.ink,
                            ),
                            onPressed: () => Navigator.of(context).maybePop(),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  appTr('Theo Dõi Tạm Ứng Quá Hạn'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: AppTypography.serif,
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.ink,
                                  ),
                                ),
                                Text(
                                  widget.eventName != null &&
                                          widget.eventName!.isNotEmpty
                                      ? widget.eventName!
                                      : appTr('Nhắc nộp hóa đơn & hoàn ứng'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.inkSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ?scanAction,
                          refreshAction,
                        ],
                      ),
                    ),

                  // 1. KPI Overview Box
                  _buildKpiSection(state, compact: compactKpi),

                  // 2. Search & Filter Bar
                  _buildFilterSection(state),

                  // 3. Danh sách phiếu
                  Expanded(
                    child: state.isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : state.errorMessage != null
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.error_outline,
                                    size: 44,
                                    color: AppColors.danger,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    state.errorMessage!,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      color: AppColors.danger,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  ElevatedButton.icon(
                                    onPressed: () => ref
                                        .read(
                                          overdueAdvanceListProvider(
                                            widget.eventId,
                                          ).notifier,
                                        )
                                        .loadOverdueVouchers(),
                                    icon: const Icon(Icons.refresh, size: 16),
                                    label: Text(appTr('Thử lại')),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : state.filteredVouchers.isEmpty
                        ? _buildEmptyState(state)
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                            itemCount: state.filteredVouchers.length,
                            itemBuilder: (context, index) {
                              final voucher = state.filteredVouchers[index];
                              return OverdueAdvanceCard(
                                voucher: voucher,
                                isClosed: widget.isClosed,
                                eventId: widget.eventId,
                                onReminderSent: () {
                                  ref
                                      .read(
                                        overdueAdvanceListProvider(
                                          widget.eventId,
                                        ).notifier,
                                      )
                                      .loadOverdueVouchers(showLoading: false);
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildKpiSection(
    OverdueAdvanceListState state, {
    required bool compact,
  }) {
    final kpi1 = _buildKpiItem(
      label: appTr('Tổng tiền quá hạn'),
      value: AppFormatters.formatVnd(state.totalOverdueAmount),
      valueColor: AppColors.danger,
      isMonospace: true,
    );
    final kpi2 = _buildKpiItem(
      label: appTr('Số phiếu trễ'),
      value: appTr('${state.totalOverdueCount} phiếu'),
      valueColor: AppColors.danger,
    );
    final kpi3 = _buildKpiItem(
      label: appTr('Trễ dài nhất'),
      value: state.maxOverdueDays > 0
          ? appTr('${state.maxOverdueDays} ngày')
          : appTr('0 ngày'),
      valueColor: AppColors.primaryDeep,
    );
    final kpi4 = _buildKpiItem(
      label: appTr('Người nhận chưa nộp'),
      value: appTr('${state.debtorCount} người'),
      valueColor: AppColors.ink,
    );

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.dangerSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFCA5A5), width: 1),
      ),
      child: compact
          ? Column(
              children: [
                Row(
                  children: [
                    Expanded(child: kpi1),
                    Container(
                      height: 32,
                      width: 1,
                      color: const Color(0xFFFCA5A5).withAlpha(120),
                    ),
                    Expanded(child: kpi2),
                  ],
                ),
                Divider(
                  height: 16,
                  color: const Color(0xFFFCA5A5).withAlpha(120),
                ),
                Row(
                  children: [
                    Expanded(child: kpi3),
                    Container(
                      height: 32,
                      width: 1,
                      color: const Color(0xFFFCA5A5).withAlpha(120),
                    ),
                    Expanded(child: kpi4),
                  ],
                ),
              ],
            )
          : Row(
              children: [
                Expanded(child: kpi1),
                Container(
                  height: 36,
                  width: 1,
                  color: const Color(0xFFFCA5A5).withAlpha(120),
                ),
                Expanded(child: kpi2),
                Container(
                  height: 36,
                  width: 1,
                  color: const Color(0xFFFCA5A5).withAlpha(120),
                ),
                Expanded(child: kpi3),
                Container(
                  height: 36,
                  width: 1,
                  color: const Color(0xFFFCA5A5).withAlpha(120),
                ),
                Expanded(child: kpi4),
              ],
            ),
    );
  }

  Widget _buildKpiItem({
    required String label,
    required String value,
    required Color valueColor,
    bool isMonospace = false,
  }) {
    return Column(
      children: [
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 10.5, color: AppColors.inkSecondary),
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: isMonospace
                ? AppTypography.mono(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: valueColor,
                  )
                : TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: valueColor,
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildFilterSection(OverdueAdvanceListState state) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        children: [
          // Search TextField
          TextField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            decoration: InputDecoration(
              hintText: appTr(
                'Tìm theo họ tên người nhận, công việc, mã phiếu...',
              ),
              hintStyle: const TextStyle(
                fontSize: 12.5,
                color: Color(0xFF8A7A70),
              ),
              prefixIcon: const Icon(Icons.search, size: 20),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        _onSearchChanged('');
                      },
                    )
                  : null,
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE8E4DF)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE8E4DF)),
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: OverdueDaysFilter.values.map((filter) {
                final isSelected = state.daysFilter == filter;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(
                      filter.label,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: isSelected
                            ? Colors.white
                            : const Color(0xFF1F1610),
                      ),
                    ),
                    selected: isSelected,
                    onSelected: (_) {
                      ref
                          .read(
                            overdueAdvanceListProvider(widget.eventId).notifier,
                          )
                          .setDaysFilter(filter);
                    },
                    selectedColor: AppColors.primary,
                    backgroundColor: AppColors.surface,
                    side: BorderSide(
                      color: isSelected ? AppColors.primary : AppColors.border,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(OverdueAdvanceListState state) {
    final hasSearchOrFilter =
        state.searchQuery.isNotEmpty ||
        state.daysFilter != OverdueDaysFilter.all;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              hasSearchOrFilter
                  ? Icons.search_off_rounded
                  : Icons.verified_outlined,
              size: 56,
              color: hasSearchOrFilter
                  ? Colors.grey.shade400
                  : const Color(0xFF047857),
            ),
            const SizedBox(height: 12),
            Text(
              hasSearchOrFilter
                  ? appTr('Không tìm thấy khoản tạm ứng nào khớp bộ lọc')
                  : appTr('Ngân sách minh bạch & đúng hạn'),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1F1610),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              hasSearchOrFilter
                  ? appTr('Vui lòng thử tìm với từ khóa hoặc mốc ngày khác')
                  : appTr(
                      'Hiện không có khoản tạm ứng nào quá hạn nộp chứng từ đối soát.',
                    ),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12.5, color: Color(0xFF6B5E55)),
            ),
          ],
        ),
      ),
    );
  }
}
