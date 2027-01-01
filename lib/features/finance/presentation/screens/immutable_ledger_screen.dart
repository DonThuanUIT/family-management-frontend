import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/security/rbac_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/heritage_card.dart';
import '../../../../core/widgets/heritage_shell_scope.dart';
import '../../../../core/widgets/heritage_status_badge.dart';
import '../../../shared/presentation/widgets/heritage_nav_bar.dart';
import '../../data/models/immutable_ledger_integrity_models.dart';
import '../../data/models/ledger_adjustment_models.dart';
import '../providers/immutable_ledger_providers.dart';
import '../widgets/immutable_ledger_detail_panel.dart';
import '../widgets/immutable_ledger_widgets.dart';
import '../../../../core/theme/app_theme.dart';

import '../../../../core/l10n/app_translator.dart';

/// Màn hình Sổ Cái Quỹ Chung Bất Biến (`ImmutableLedgerScreen`, US-61 / US-62):
/// - Bảng lịch sử dòng tiền kèm cột `Biến động` & `Số dư lũy kế` tức thời.
/// - Tag liên kết nhảy nhanh giữa bút toán gốc ↔ bút toán bù trừ (tự cuộn + highlight).
/// - Lọc khoảng ngày (`from`/`to`), đảo chiều sắp xếp (`DESC`/`ASC`), lịch Dương + Âm lịch.
/// - Tuyệt đối không có nút Sửa / Xóa ở mọi vai trò; kiểm toán trực tiếp SHA-256.
class ImmutableLedgerScreen extends ConsumerStatefulWidget {
  final String? initialTransactionId;

  const ImmutableLedgerScreen({super.key, this.initialTransactionId});

  @override
  ConsumerState<ImmutableLedgerScreen> createState() =>
      _ImmutableLedgerScreenState();
}

class _ImmutableLedgerScreenState extends ConsumerState<ImmutableLedgerScreen> {
  final TextEditingController _searchController = TextEditingController();
  final Map<String, GlobalKey> _rowKeys = {};
  Timer? _searchDebounce;
  Timer? _highlightTimer;
  bool _mobileSheetOpen = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      await ref
          .read(immutableLedgerProvider.notifier)
          .loadInitial(initialTransactionId: widget.initialTransactionId);
      if (!mounted) return;
      final isDesktop = MediaQuery.of(context).size.width >= 900;
      if (!isDesktop &&
          widget.initialTransactionId != null &&
          widget.initialTransactionId!.trim().isNotEmpty) {
        _openMobileDetailSheet();
      }
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _highlightTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  GlobalKey _rowKeyFor(String txId) =>
      _rowKeys.putIfAbsent(txId, () => GlobalKey());

  void _onSearchChanged(String raw) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      ref.read(immutableLedgerProvider.notifier).setKeyword(raw);
    });
    setState(() {});
  }

  Future<void> _onPeriodSelected(ImmutableLedgerPeriod? chosen) async {
    if (chosen == null) return;
    final notifier = ref.read(immutableLedgerProvider.notifier);
    if (chosen == ImmutableLedgerPeriod.custom) {
      final current = ref.read(immutableLedgerProvider);
      final now = DateTime.now();
      final picked = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2020, 1, 1),
        lastDate: DateTime(now.year + 1, 12, 31),
        initialDateRange: current.customFrom != null && current.customTo != null
            ? DateTimeRange(start: current.customFrom!, end: current.customTo!)
            : null,
        helpText: appTr('Chọn khoảng thời gian đối chiếu Sổ cái'),
        saveText: appTr('Áp dụng'),
      );
      if (!mounted || picked == null) return;
      await notifier.setPeriod(
        ImmutableLedgerPeriod.custom,
        customFrom: picked.start,
        customTo: picked.end,
      );
      return;
    }
    await notifier.setPeriod(chosen);
  }

  Future<void> _copyHash(String hash) async {
    await Clipboard.setData(ClipboardData(text: hash));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          appTr('Đã sao chép SHA-256: ${shortLedgerHashCompact(hash)}'),
        ),
        backgroundColor: AppColors.ink,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _handleRunAudit() async {
    final notifier = ref.read(immutableLedgerProvider.notifier);
    final report = await notifier.runIntegrityAudit();
    if (!mounted) return;
    final state = ref.read(immutableLedgerProvider);

    if (report == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            state.auditErrorMessage ??
                appTr('Không thể kiểm toán chuỗi SHA-256 lúc này.'),
          ),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          report.valid
              ? appTr(
                  'Kiểm tra thành công: ${report.verifiedEntries}/${report.totalEntries} giao dịch khớp mã SHA-256.',
                )
              : appTr(
                  'Cảnh báo: Phát hiện ${report.brokenLinks.length} giao dịch sai lệch dữ liệu SHA-256!',
                ),
        ),
        backgroundColor: report.valid ? AppColors.tealLedger : AppColors.danger,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _handleSelectItem(LedgerHistoryItemModel item, bool isDesktop) {
    ref.read(immutableLedgerProvider.notifier).selectTransaction(item);
    if (!isDesktop && !_mobileSheetOpen) {
      _openMobileDetailSheet();
    }
  }

  void _handleInspectTxId(String txId, bool isDesktop) {
    ref.read(immutableLedgerProvider.notifier).selectTransactionById(txId);
    if (!isDesktop && !_mobileSheetOpen) {
      _openMobileDetailSheet();
    }
  }

  Future<void> _handleQuickJump(String targetTxId, bool isDesktop) async {
    final targetKey = _rowKeys[targetTxId];
    final targetContext = targetKey?.currentContext;
    if (targetContext != null && targetContext.mounted) {
      ref
          .read(immutableLedgerProvider.notifier)
          .setHighlightedTransaction(targetTxId);
      _highlightTimer?.cancel();
      _highlightTimer = Timer(const Duration(milliseconds: 2100), () {
        if (mounted) {
          ref
              .read(immutableLedgerProvider.notifier)
              .setHighlightedTransaction(null);
        }
      });

      await Scrollable.ensureVisible(
        targetContext,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        alignment: 0.45,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(appTr('Đã nhảy tới giao dịch $targetTxId')),
            backgroundColor: AppColors.ink,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
      return;
    }

    _handleInspectTxId(targetTxId, isDesktop);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            appTr(
              'Giao dịch $targetTxId nằm ngoài bộ lọc hiện tại — đã mở thẳng chi tiết.',
            ),
          ),
          backgroundColor: AppColors.ink,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  void _handleProposeAdjustment(
    String transactionId, {
    bool fromSheet = false,
  }) {
    final encoded = Uri.encodeComponent(transactionId);
    if (fromSheet && _mobileSheetOpen) {
      Navigator.of(context).pop();
    }
    context.push('/finance/ledger/propose-adjustment?transactionId=$encoded');
  }

  void _openMobileDetailSheet() {
    _mobileSheetOpen = true;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return Consumer(
          builder: (ctx, sheetRef, _) {
            final ledgerState = sheetRef.watch(immutableLedgerProvider);
            final session = sheetRef.watch(dualRbacSessionProvider);
            final detail = ledgerState.selectedDetail;
            final txId =
                detail?.transactionId ??
                ledgerState.selectedTransactionId ??
                '';
            final canPropose =
                detail != null &&
                session.canProposeLedgerAdjustment(eventId: detail.eventId);

            return FractionallySizedBox(
              heightFactor: 0.88,
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
                child: Material(
                  color: Colors.white,
                  child: ImmutableLedgerDetailPanel(
                    item: detail,
                    blockNumber: txId.isNotEmpty
                        ? ledgerState.blockNumberForId(txId)
                        : null,
                    isLoading: ledgerState.isLoadingDetail,
                    errorMessage: ledgerState.detailErrorMessage,
                    brokenLink: txId.isNotEmpty
                        ? ledgerState.brokenLinkFor(txId)
                        : null,
                    blockNumbersByTxId: ledgerState.blockNumbersByTxId,
                    canProposeAdjustment: canPropose,
                    isBottomSheet: true,
                    onClose: () => Navigator.of(sheetCtx).pop(),
                    onCopyHash: _copyHash,
                    onJumpToTransaction: (targetId) => sheetRef
                        .read(immutableLedgerProvider.notifier)
                        .selectTransactionById(targetId),
                    onProposeAdjustment: (id) =>
                        _handleProposeAdjustment(id, fromSheet: true),
                  ),
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      _mobileSheetOpen = false;
      if (mounted) {
        ref.read(immutableLedgerProvider.notifier).clearSelection();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(immutableLedgerProvider);
    final session = ref.watch(dualRbacSessionProvider);
    final isDesktop = MediaQuery.of(context).size.width >= 900;
    final canProposeBanner = session.canAccessLedgerAdjustmentProposal;
    final canPerformAnnualAudit = session.canPerformAnnualLedgerAudit;

    return Scaffold(
      backgroundColor: HeritageShellScope.scaffoldBackgroundColor(context),
      appBar: HeritageShellScope.appBarOrNull(
        context,
        const HeritageNavBar(currentRoute: '/finance/ledger'),
      ),
      bottomNavigationBar: const HeritageBottomNavBar(
        currentRoute: '/finance/ledger',
      ),
      body: Stack(
        children: [
          RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () =>
                ref.read(immutableLedgerProvider.notifier).refresh(),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.symmetric(
                horizontal: isDesktop ? 24 : 12,
                vertical: isDesktop ? 20 : 12,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (isDesktop) ...[
                        ImmutableLedgerHeritageBanner(
                          report: state.integrityReport,
                          totalElements: state.totalElements,
                          isAuditing: state.isAuditing,
                          onRunAudit: _handleRunAudit,
                          canProposeAdjustment: canProposeBanner,
                          onProposeAdjustment: () => context.push(
                            '/finance/ledger/propose-adjustment',
                          ),
                          onOpenAnnualAudit: canPerformAnnualAudit
                              ? () =>
                                    context.push('/finance/ledger/annual-audit')
                              : null,
                        ),
                        const SizedBox(height: 16),
                      ] else ...[
                        _buildMobileHeaderCard(
                          state,
                          canProposeBanner,
                          canPerformAnnualAudit,
                        ),
                        const SizedBox(height: 10),
                      ],
                      if (state.integrityReport != null &&
                          !state.integrityReport!.valid) ...[
                        ImmutableLedgerBrokenAlertBanner(
                          report: state.integrityReport!,
                          onInspectBroken: (txId) =>
                              _handleInspectTxId(txId, isDesktop),
                        ),
                        const SizedBox(height: 16),
                      ] else if (!state.isLoading &&
                          !state.isAuditing &&
                          state.integrityReport == null) ...[
                        Container(
                          key: const Key('unverified_sha256_banner'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.amberSoft,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFFDE68A)),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.help_outline_rounded,
                                size: 18,
                                color: Color(0xFFB45309),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  state.auditErrorMessage ??
                                      appTr(
                                        'Chưa xác minh mã SHA-256 cho Sổ cái. Bấm "Kiểm tra lại" để kiểm tra toàn vẹn.',
                                      ),
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF92400E),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              TextButton.icon(
                                onPressed: _handleRunAudit,
                                icon: const Icon(
                                  Icons.verified_user_outlined,
                                  size: 16,
                                ),
                                label: Text(appTr('Kiểm tra lại')),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      ImmutableLedgerKpiSection(
                        summary: state.summary,
                        totalElements: state.totalElements,
                        isDesktop: isDesktop,
                      ),
                      if (state.hasDateFilter) ...[
                        const SizedBox(height: 12),
                        ImmutableLedgerPeriodReconciliationStrip(
                          periodLabel: state.period.displayLabel(
                            customFrom: state.customFrom,
                            customTo: state.customTo,
                          ),
                          summary: state.summary,
                        ),
                      ],
                      SizedBox(height: isDesktop ? 16 : 12),
                      if (isDesktop)
                        _buildDesktopLedgerCard(state)
                      else
                        _buildMobileLedgerSection(state),
                      if (session.canViewAnnualFundFlowReport) ...[
                        const SizedBox(height: 14),
                        Align(
                          alignment: Alignment.centerRight,
                          child: OutlinedButton.icon(
                            onPressed: () =>
                                context.push('/reports/annual-fund-flow'),
                            icon: const Icon(
                              Icons.monitor_heart_outlined,
                              size: 16,
                            ),
                            label: Text(appTr('Báo Cáo Sức Khỏe Tài Chính')),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              backgroundColor: AppColors.goldSoft,
                              side: const BorderSide(
                                color: AppColors.gold,
                                width: 1.2,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppRadius.md,
                                ),
                              ),
                              textStyle: const TextStyle(
                                fontFamily: AppTypography.sans,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Slide-over inspection drawer on Desktop
          if (isDesktop && state.selectedTransactionId != null)
            Positioned.fill(
              child: GestureDetector(
                onTap: () =>
                    ref.read(immutableLedgerProvider.notifier).clearSelection(),
                child: Container(
                  color: AppColors.ink.withValues(alpha: 0.35),
                  alignment: Alignment.centerRight,
                  child: GestureDetector(
                    onTap: () {},
                    child: Container(
                      width: 456,
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(context).size.width * 0.92,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        border: const Border(
                          left: BorderSide(color: AppColors.border),
                        ),
                        boxShadow: AppShadows.elevatedShadow,
                      ),
                      child: ImmutableLedgerDetailPanel(
                        item: state.selectedDetail,
                        blockNumber: state.selectedTransactionId != null
                            ? state.blockNumberForId(
                                state.selectedTransactionId!,
                              )
                            : null,
                        isLoading: state.isLoadingDetail,
                        errorMessage: state.detailErrorMessage,
                        brokenLink: state.selectedTransactionId != null
                            ? state.brokenLinkFor(state.selectedTransactionId!)
                            : null,
                        blockNumbersByTxId: state.blockNumbersByTxId,
                        canProposeAdjustment:
                            state.selectedDetail != null &&
                            session.canProposeLedgerAdjustment(
                              eventId: state.selectedDetail!.eventId,
                            ),
                        isBottomSheet: false,
                        onClose: () => ref
                            .read(immutableLedgerProvider.notifier)
                            .clearSelection(),
                        onCopyHash: _copyHash,
                        onJumpToTransaction: (txId) => ref
                            .read(immutableLedgerProvider.notifier)
                            .selectTransactionById(txId),
                        onProposeAdjustment: _handleProposeAdjustment,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMobileHeaderCard(
    ImmutableLedgerState state,
    bool canProposeBanner,
    bool canPerformAnnualAudit,
  ) {
    final isBroken =
        state.integrityReport != null && !state.integrityReport!.valid;
    final isVerified =
        state.integrityReport != null && state.integrityReport!.valid;
    return HeritageCard(
      padding: const EdgeInsets.all(14),
      topAccentColor: isBroken
          ? AppColors.danger
          : (isVerified ? AppColors.primary : const Color(0xFFD97706)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                appTr('Sổ quỹ chung'),
                style: TextStyle(
                  fontFamily: AppTypography.serif,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppColors.ink,
                ),
              ),
              HeritageStatusBadge(
                label: isBroken
                    ? appTr('Cảnh báo SHA-256')
                    : (isVerified
                          ? appTr('Không thể sửa/xóa • SHA-256')
                          : appTr('Chưa xác minh SHA-256')),
                tone: isBroken
                    ? HeritageBadgeTone.danger
                    : (isVerified
                          ? HeritageBadgeTone.emerald
                          : HeritageBadgeTone.amber),
                icon: isBroken
                    ? Icons.warning_amber_rounded
                    : (isVerified
                          ? Icons.verified_user_outlined
                          : Icons.help_outline_rounded),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ElevatedButton.icon(
                onPressed: state.isAuditing ? null : _handleRunAudit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  textStyle: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                icon: state.isAuditing
                    ? const SizedBox(
                        width: 13,
                        height: 13,
                        child: CircularProgressIndicator(
                          strokeWidth: 1.8,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.fact_check_outlined, size: 15),
                label: Text(
                  state.isAuditing ? appTr('Đang kiểm...') : appTr('Kiểm tra'),
                ),
              ),
              if (canPerformAnnualAudit)
                OutlinedButton.icon(
                  onPressed: () => context.push('/finance/ledger/annual-audit'),
                  icon: const Icon(
                    Icons.assignment_turned_in_outlined,
                    size: 15,
                  ),
                  label: Text(appTr('Kiểm kê hằng năm')),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.tealLedger,
                    backgroundColor: AppColors.surface,
                    side: const BorderSide(color: AppColors.tealLedger),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    textStyle: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              if (canProposeBanner)
                OutlinedButton.icon(
                  onPressed: () =>
                      context.push('/finance/ledger/propose-adjustment'),
                  icon: const Icon(Icons.balance_outlined, size: 15),
                  label: Text(appTr('Đề xuất điều chỉnh')),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    backgroundColor: AppColors.goldSoft,
                    side: const BorderSide(color: AppColors.gold),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    textStyle: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopLedgerCard(ImmutableLedgerState state) {
    final verifiedCount = state.integrityReport?.verifiedEntries ?? 0;
    final totalCount =
        state.integrityReport?.totalEntries ?? state.totalElements;
    final isBroken =
        state.integrityReport != null && !state.integrityReport!.valid;
    final isVerified =
        state.integrityReport != null && state.integrityReport!.valid;

    return HeritageCard(
      padding: EdgeInsets.zero,
      borderRadius: AppRadius.lg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Integrated 2-Row Card Toolbar (Title + Period + Sort + Search + Type Chips)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          appTr('Lịch sử dòng tiền không thể chỉnh sửa'),
                          style: TextStyle(
                            fontFamily: AppTypography.serif,
                            fontSize: 15.5,
                            fontWeight: FontWeight.bold,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceSubtle,
                            borderRadius: BorderRadius.circular(AppRadius.full),
                          ),
                          child: Text(
                            appTr('${state.totalElements} giao dịch'),
                            style: AppTypography.mono(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.inkSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _buildPeriodDropdown(state),
                        _buildSortToggleButton(state),
                        SizedBox(width: 245, child: _buildSearchField()),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _buildFilterChipsWrap(state),
              ],
            ),
          ),

          if (state.isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            )
          else if (state.errorMessage != null)
            _buildErrorBox(state.errorMessage!)
          else if (state.items.isEmpty)
            _buildEmptyBox(state)
          else
            ImmutableLedgerDesktopTable(
              items: state.items,
              blockNumbersByTxId: state.blockNumbersByTxId,
              resolveBlockNumber: state.blockNumberFor,
              isTransactionBroken: state.isTransactionBroken,
              selectedTransactionId: state.selectedTransactionId,
              highlightedTransactionId: state.highlightedTransactionId,
              sortDirection: state.sortDirection,
              rowKeyBuilder: _rowKeyFor,
              onSelectItem: (item) => _handleSelectItem(item, true),
              onQuickJump: (txId) => _handleQuickJump(txId, true),
              onCopyHash: _copyHash,
            ),

          if (state.totalPages > 1) _buildPaginationBar(state),

          // Calm Immutable Footer
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: const BoxDecoration(
              color: AppColors.canvas,
              border: Border(top: BorderSide(color: AppColors.border)),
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
                    Icon(
                      Icons.verified_user_outlined,
                      size: 14,
                      color: AppColors.tealLedger,
                    ),
                    SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        appTr(
                          'Bấm vào từng dòng để xem mã xác thực SHA-256 • Không cho phép Sửa hoặc Xóa.',
                        ),
                        style: TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 12,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  isBroken
                      ? appTr(
                          'Cảnh báo • ${state.integrityReport!.brokenLinks.length} giao dịch sai lệch SHA-256',
                        )
                      : (isVerified
                            ? appTr(
                                'Toàn vẹn • $verifiedCount/$totalCount giao dịch SHA-256',
                              )
                            : appTr('Chưa xác minh SHA-256')),
                  style: AppTypography.mono(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: isBroken
                        ? AppColors.danger
                        : (isVerified
                              ? AppColors.inkMuted
                              : const Color(0xFFB45309)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileLedgerSection(ImmutableLedgerState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: _buildPeriodDropdown(state, compact: true)),
            const SizedBox(width: 8),
            _buildSortToggleButton(state, compact: true),
          ],
        ),
        const SizedBox(height: 8),
        _buildSearchField(),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ImmutableLedgerFilter.values
                .map(
                  (f) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _buildSingleFilterChip(f, state.filter == f),
                  ),
                )
                .toList(),
          ),
        ),
        const SizedBox(height: 12),
        if (state.isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          )
        else if (state.errorMessage != null)
          _buildErrorBox(state.errorMessage!)
        else if (state.items.isEmpty)
          _buildEmptyBox(state)
        else ...[
          for (var i = 0; i < state.items.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            ImmutableLedgerMobileCard(
              key: _rowKeyFor(state.items[i].transactionId),
              item: state.items[i],
              blockNumber: state.blockNumberFor(state.items[i], i),
              blockNumbersByTxId: state.blockNumbersByTxId,
              sortDirection: state.sortDirection,
              isBroken: state.isTransactionBroken(state.items[i].transactionId),
              isHighlighted:
                  state.highlightedTransactionId ==
                  state.items[i].transactionId,
              onTap: () => _handleSelectItem(state.items[i], false),
              onQuickJump: (txId) => _handleQuickJump(txId, false),
              onCopyHash: () => _copyHash(state.items[i].recordHash),
            ),
          ],
          if (state.totalPages > 1) ...[
            const SizedBox(height: 12),
            _buildPaginationBar(state),
          ],
        ],
      ],
    );
  }

  Widget _buildPeriodDropdown(
    ImmutableLedgerState state, {
    bool compact = false,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 12,
        vertical: compact ? 2 : 3,
      ),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: state.hasDateFilter ? AppColors.primary : AppColors.border,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<ImmutableLedgerPeriod>(
          menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
          borderRadius: AppTheme.dropdownBorderRadius,
          dropdownColor: AppColors.surface,
          value: state.period,
          isDense: true,
          isExpanded: compact,
          icon: const Icon(
            Icons.calendar_today_outlined,
            size: 14,
            color: AppColors.inkSecondary,
          ),
          style: const TextStyle(
            fontFamily: AppTypography.sans,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
          ),
          items: ImmutableLedgerPeriod.values
              .map(
                (p) => DropdownMenuItem<ImmutableLedgerPeriod>(
                  value: p,
                  child: Text(
                    p == state.period
                        ? p.displayLabel(
                            customFrom: state.customFrom,
                            customTo: state.customTo,
                          )
                        : p.label,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
          onChanged: _onPeriodSelected,
        ),
      ),
    );
  }

  Widget _buildSortToggleButton(
    ImmutableLedgerState state, {
    bool compact = false,
  }) {
    final isDesc = state.sortDirection == 'DESC';
    return OutlinedButton(
      onPressed: () =>
          ref.read(immutableLedgerProvider.notifier).toggleSortDirection(),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.inkSecondary,
        backgroundColor: AppColors.canvas,
        side: const BorderSide(color: AppColors.border),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 10 : 12,
          vertical: compact ? 9 : 11,
        ),
        minimumSize: const Size(0, 38),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
        textStyle: const TextStyle(
          fontFamily: AppTypography.sans,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
      ),
      child: Text(isDesc ? appTr('Mới nhất ↓') : appTr('Cũ nhất ↑')),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: _onSearchChanged,
      onSubmitted: (val) {
        _searchDebounce?.cancel();
        ref.read(immutableLedgerProvider.notifier).setKeyword(val);
      },
      style: const TextStyle(
        fontFamily: AppTypography.sans,
        fontSize: 13,
        color: AppColors.ink,
      ),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: AppColors.canvas,
        hintText: appTr('Tìm mã GD, nội dung, SHA-256...'),
        hintStyle: const TextStyle(
          fontFamily: AppTypography.sans,
          fontSize: 12.5,
          color: AppColors.inkMuted,
        ),
        prefixIcon: const Icon(
          Icons.search,
          size: 18,
          color: AppColors.inkMuted,
        ),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                onPressed: () {
                  _searchController.clear();
                  _searchDebounce?.cancel();
                  ref.read(immutableLedgerProvider.notifier).setKeyword('');
                  setState(() {});
                },
                icon: const Icon(Icons.close, size: 16),
              )
            : null,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: AppColors.primary),
        ),
      ),
    );
  }

  Widget _buildFilterChipsWrap(ImmutableLedgerState state) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: ImmutableLedgerFilter.values
          .map((f) => _buildSingleFilterChip(f, state.filter == f))
          .toList(),
    );
  }

  Widget _buildSingleFilterChip(ImmutableLedgerFilter filter, bool isSelected) {
    return FilterChip(
      label: Text(filter.label),
      selected: isSelected,
      showCheckmark: false,
      onSelected: (_) =>
          ref.read(immutableLedgerProvider.notifier).setFilter(filter),
      selectedColor: AppColors.primary,
      backgroundColor: AppColors.surface,
      side: BorderSide(
        color: isSelected ? AppColors.primary : AppColors.border,
      ),
      labelStyle: TextStyle(
        fontFamily: AppTypography.sans,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: isSelected ? Colors.white : AppColors.inkSecondary,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    );
  }

  Widget _buildPaginationBar(ImmutableLedgerState state) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            Text(
              'Trang ${state.page + 1} / ${state.totalPages}',
              style: AppTypography.mono(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.inkSecondary,
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed: state.page > 0
                      ? () => ref
                            .read(immutableLedgerProvider.notifier)
                            .goToPage(state.page - 1)
                      : null,
                  child: Text(appTr('Trước')),
                ),
                OutlinedButton(
                  onPressed: state.page + 1 < state.totalPages
                      ? () => ref
                            .read(immutableLedgerProvider.notifier)
                            .goToPage(state.page + 1)
                      : null,
                  child: const Text('Sau'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorBox(String message) {
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        children: [
          const Icon(Icons.error_outline, size: 36, color: AppColors.danger),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppTypography.sans,
              fontSize: 13,
              color: AppColors.inkSecondary,
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () =>
                ref.read(immutableLedgerProvider.notifier).refresh(),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: Text(appTr('Thử lại')),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyBox(ImmutableLedgerState state) {
    final hasFilter =
        state.filter != ImmutableLedgerFilter.all ||
        state.keyword.trim().isNotEmpty ||
        state.hasDateFilter;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 42, horizontal: 20),
      child: Column(
        children: [
          const Icon(
            Icons.verified_user_outlined,
            size: 36,
            color: AppColors.tealLedger,
          ),
          const SizedBox(height: 10),
          Text(
            hasFilter
                ? appTr('Không tìm thấy giao dịch phù hợp bộ lọc')
                : appTr('Sổ cái Quỹ chung chưa có giao dịch nào'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppTypography.sans,
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.ink,
            ),
          ),
          if (hasFilter) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () {
                _searchController.clear();
                _searchDebounce?.cancel();
                ref.read(immutableLedgerProvider.notifier).clearFilters();
                setState(() {});
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.border),
              ),
              child: Text(appTr('Xóa bộ lọc')),
            ),
          ],
        ],
      ),
    );
  }
}
