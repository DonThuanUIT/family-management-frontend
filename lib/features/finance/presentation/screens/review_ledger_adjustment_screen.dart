import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/security/rbac_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/heritage_shell_scope.dart';
import '../../data/models/ledger_adjustment_models.dart';
import '../providers/ledger_review_providers.dart';
import '../widgets/adjustment_review_detail_panel.dart';
import '../widgets/review_decision_dialogs.dart';

import '../../../../core/l10n/app_translator.dart';

/// Màn hình Duyệt Bù Trừ Sổ Cái dành cho Trưởng tộc / Quản trị viên (US-59).
/// Sử dụng bố cục Master-Detail thích ứng trên Desktop Web (>= 1024px)
/// và chuyển đổi List <-> Detail kèm thanh hành động ghim đáy trên Mobile.
class ReviewLedgerAdjustmentScreen extends ConsumerStatefulWidget {
  final String? initialRequestId;

  const ReviewLedgerAdjustmentScreen({super.key, this.initialRequestId});

  @override
  ConsumerState<ReviewLedgerAdjustmentScreen> createState() =>
      _ReviewLedgerAdjustmentScreenState();
}

class _ReviewLedgerAdjustmentScreenState
    extends ConsumerState<ReviewLedgerAdjustmentScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _mobileShowingDetail = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialRequestId != null &&
        widget.initialRequestId!.trim().isNotEmpty) {
      _mobileShowingDetail = true;
    }
    Future.microtask(
      () => ref
          .read(ledgerReviewQueueProvider.notifier)
          .loadQueue(
            showLoading: true,
            preferredRequestId: widget.initialRequestId,
          ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openApproveDialog(
    LedgerAdjustmentRequestModel req,
    double currentFundBalance,
  ) async {
    final notifier = ref.read(ledgerReviewQueueProvider.notifier);
    final result = await ApproveLedgerAdjustmentDialog.show(
      context,
      request: req,
      currentFundBalance: currentFundBalance,
      onConfirm:
          ({
            String? description,
            String? rejectionReason,
            String? confirmPassword,
          }) {
            return notifier.submitReview(
              requestId: req.requestId,
              approved: true,
              description: description,
              confirmPassword: confirmPassword,
            );
          },
    );

    if (result != null && mounted) {
      final newTxId = result.ledgerEntry?.transactionId ?? '';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            newTxId.isNotEmpty
                ? appTr(
                    'Đã phê duyệt ${req.requestId} và ghi giao dịch $newTxId vào Sổ cái!',
                  )
                : appTr('Đã phê duyệt đề xuất ${req.requestId} thành công!'),
          ),
          backgroundColor: AppColors.tealLedger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _openRejectDialog(LedgerAdjustmentRequestModel req) async {
    final notifier = ref.read(ledgerReviewQueueProvider.notifier);
    final result = await RejectLedgerAdjustmentDialog.show(
      context,
      request: req,
      onConfirm:
          ({
            String? description,
            String? rejectionReason,
            String? confirmPassword,
          }) {
            return notifier.submitReview(
              requestId: req.requestId,
              approved: false,
              rejectionReason: rejectionReason,
            );
          },
    );

    if (result != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            appTr(
              'Đã từ chối đề xuất ${req.requestId} và ghi nhận lý do phản hồi.',
            ),
          ),
          backgroundColor: AppColors.sidebarBg,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Widget _buildBalancePill(double currentFundBalance) {
    return Container(
      key: const Key('header_fund_balance_pill'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.emeraldSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.tealLedger.withAlpha(80)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            appTr('Số dư Quỹ: '),
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.bold,
              color: AppColors.tealLedger,
            ),
          ),
          Text(
            AppFormatters.formatVnd(currentFundBalance),
            style: AppTypography.mono(
              fontSize: 13.5,
              fontWeight: FontWeight.bold,
              color: AppColors.tealLedger,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRefreshButton(LedgerReviewQueueState state) {
    return IconButton(
      key: const Key('refresh_review_queue_button'),
      tooltip: appTr('Làm mới danh sách'),
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      style: IconButton.styleFrom(
        backgroundColor: AppColors.canvas,
        side: const BorderSide(color: AppColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onPressed: state.isLoading
          ? null
          : () => ref
                .read(ledgerReviewQueueProvider.notifier)
                .loadQueue(showLoading: true),
      icon: const Icon(
        Icons.refresh_rounded,
        size: 20,
        color: AppColors.inkSecondary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(dualRbacSessionProvider);
    final state = ref.watch(ledgerReviewQueueProvider);
    final canApprove = session.canApproveLedgerAdjustment;

    final isInsideShell = HeritageShellScope.isInside(context);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isStandaloneDesktop = screenWidth >= 900;
    final showStandaloneBalancePill = screenWidth >= 720;

    final selected = state.selectedRequest;
    final isPendingSelected =
        selected != null &&
        selected.approvalStatus == LedgerAdjustmentStatusEnum.pending;
    final isSelfProposal =
        isPendingSelected &&
        session.accountId.trim().isNotEmpty &&
        selected.proposedByAccountId.trim().toLowerCase() ==
            session.accountId.trim().toLowerCase();
    final isOverdraftSelected =
        isPendingSelected &&
        (state.currentFundBalance + selected.proposedAdjustmentAmount < 0);

    final mobileSubtitle = _mobileShowingDetail
        ? appTr('Kiểm tra & khóa dữ liệu Sổ quỹ')
        : appTr('Chọn đề xuất cần kiểm tra');

    return Scaffold(
      backgroundColor: HeritageShellScope.scaffoldBackgroundColor(context),
      appBar: isInsideShell
          ? null
          : AppBar(
              backgroundColor: AppColors.surface,
              elevation: 0,
              scrolledUnderElevation: 1,
              shape: const Border(bottom: BorderSide(color: AppColors.border)),
              leading: IconButton(
                key: const Key('review_back_button'),
                tooltip: appTr('Quay lại'),
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: const Icon(
                  Icons.arrow_back_ios_new,
                  size: 18,
                  color: AppColors.ink,
                ),
                onPressed: () {
                  if (!isStandaloneDesktop && _mobileShowingDetail) {
                    setState(() => _mobileShowingDetail = false);
                  } else {
                    Navigator.of(context).maybePop();
                  }
                },
              ),
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    appTr('Duyệt điều chỉnh sổ quỹ'),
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
                    isStandaloneDesktop
                        ? appTr('Trưởng tộc kiểm tra & khóa dữ liệu Sổ quỹ')
                        : mobileSubtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.inkSecondary,
                      fontWeight: FontWeight.normal,
                    ),
                  ),
                ],
              ),
              actions: [
                if (showStandaloneBalancePill)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Center(
                      child: _buildBalancePill(state.currentFundBalance),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: _buildRefreshButton(state),
                ),
              ],
            ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final desktopLayout = constraints.maxWidth >= 900;
          final showInlineBalancePill = constraints.maxWidth >= 560;

          final inlineShellBar = isInsideShell
              ? Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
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
                        key: const Key('review_back_button'),
                        tooltip: appTr('Quay lại'),
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(
                          Icons.arrow_back_ios_new,
                          size: 18,
                          color: AppColors.ink,
                        ),
                        onPressed: () {
                          if (!desktopLayout && _mobileShowingDetail) {
                            setState(() => _mobileShowingDetail = false);
                          } else {
                            Navigator.of(context).maybePop();
                          }
                        },
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              appTr('Duyệt điều chỉnh sổ quỹ'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: AppTypography.serif,
                                fontSize: 16.5,
                                fontWeight: FontWeight.bold,
                                color: AppColors.ink,
                              ),
                            ),
                            Text(
                              desktopLayout
                                  ? appTr(
                                      'Trưởng tộc kiểm tra & khóa dữ liệu Sổ quỹ',
                                    )
                                  : mobileSubtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.inkSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (showInlineBalancePill) ...[
                        const SizedBox(width: 8),
                        _buildBalancePill(state.currentFundBalance),
                      ],
                      const SizedBox(width: 8),
                      _buildRefreshButton(state),
                    ],
                  ),
                )
              : null;

          if (state.isLoading) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (inlineShellBar != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1280),
                        child: inlineShellBar,
                      ),
                    ),
                  ),
                const Expanded(
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                ),
              ],
            );
          }

          if (state.errorMessage != null && state.items.isEmpty) {
            return _buildFullErrorState(state.errorMessage!);
          }

          if (desktopLayout) {
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1280),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (inlineShellBar != null) ...[
                        inlineShellBar,
                        const SizedBox(height: 14),
                      ],
                      if (!canApprove) ...[
                        _buildRbacGuardBanner(),
                        const SizedBox(height: 14),
                      ],
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                              width: constraints.maxWidth >= 1160 ? 372 : 330,
                              child: _buildQueuePanel(
                                state: state,
                                isDesktop: true,
                              ),
                            ),
                            const SizedBox(width: 20),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(
                                    child: selected == null
                                        ? _buildEmptyDetailCard()
                                        : SingleChildScrollView(
                                            padding: const EdgeInsets.only(
                                              bottom: 12,
                                            ),
                                            child: AdjustmentReviewDetailPanel(
                                              request: selected,
                                              originalTransaction: state
                                                  .selectedOriginalTransaction,
                                              isLoadingOriginal:
                                                  state.isLoadingDetail,
                                              sealedEntry:
                                                  state.selectedSealedEntry,
                                              currentFundBalance:
                                                  state.currentFundBalance,
                                            ),
                                          ),
                                  ),
                                  if (isPendingSelected) ...[
                                    const SizedBox(height: 12),
                                    _buildDesktopDecisionBar(
                                      selected: selected,
                                      currentFundBalance:
                                          state.currentFundBalance,
                                      canApprove: canApprove,
                                      isSelfProposal: isSelfProposal,
                                      isOverdraft: isOverdraftSelected,
                                      isSubmitting: state.isSubmittingReview,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          // MOBILE / COMPACT LAYOUT: List <-> Detail + sticky decision bar driven by SAME desktopLayout bool
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (inlineShellBar != null) ...[
                        inlineShellBar,
                        const SizedBox(height: 12),
                      ],
                      if (!canApprove) ...[
                        _buildRbacGuardBanner(),
                        const SizedBox(height: 12),
                      ],
                      Expanded(
                        child: !_mobileShowingDetail
                            ? _buildQueuePanel(state: state, isDesktop: false)
                            : (selected == null
                                  ? _buildEmptyDetailCard()
                                  : SingleChildScrollView(
                                      padding: const EdgeInsets.only(
                                        bottom: 12,
                                      ),
                                      child: AdjustmentReviewDetailPanel(
                                        request: selected,
                                        originalTransaction:
                                            state.selectedOriginalTransaction,
                                        isLoadingOriginal:
                                            state.isLoadingDetail,
                                        sealedEntry: state.selectedSealedEntry,
                                        currentFundBalance:
                                            state.currentFundBalance,
                                      ),
                                    )),
                      ),
                    ],
                  ),
                ),
              ),
              if (_mobileShowingDetail && isPendingSelected && !state.isLoading)
                _buildMobileStickyDecisionBar(
                  selected: selected,
                  currentFundBalance: state.currentFundBalance,
                  canApprove: canApprove,
                  isSelfProposal: isSelfProposal,
                  isOverdraft: isOverdraftSelected,
                  isSubmitting: state.isSubmittingReview,
                  useBottomSafeArea: !isInsideShell,
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildRbacGuardBanner() {
    return Container(
      key: const Key('review_rbac_warning_banner'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.amberSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.gold.withAlpha(110)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.shield_outlined, color: AppColors.goldText, size: 22),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              appTr(
                'Phiên hiện tại chỉ có quyền xem. Chỉ Trưởng tộc (ROLE_CLAN_HEAD) hoặc Quản trị viên (ROLE_ADMIN) mới có quyền phê duyệt hoặc từ chối đề xuất điều chỉnh Sổ cái.',
              ),
              style: TextStyle(
                fontSize: 13.5,
                color: AppColors.inkSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFullErrorState(String message) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  color: Color(0xFFBA1A1A),
                  size: 38,
                ),
                const SizedBox(height: 10),
                Text(
                  appTr('Không thể tải danh sách đề xuất điều chỉnh'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1C1A),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: Color(0xFF58413F),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => ref
                      .read(ledgerReviewQueueProvider.notifier)
                      .loadQueue(showLoading: true),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(
                    appTr('Thử tải lại'),
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQueuePanel({
    required LedgerReviewQueueState state,
    required bool isDesktop,
  }) {
    final notifier = ref.read(ledgerReviewQueueProvider.notifier);
    final filtered = state.filteredItems;

    return Container(
      key: const Key('review_queue_panel'),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE6DFD8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        appTr('Hàng Chờ Kiểm tra'),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1A1C1A),
                        ),
                      ),
                    ),
                    if (!isDesktop)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFECFDF5),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFF99F6E4)),
                        ),
                        child: Text(
                          appTr(
                            'Quỹ: ${AppFormatters.formatVnd(state.currentFundBalance)}',
                          ),
                          style: const TextStyle(
                            fontFamily: AppTypography.monoFamily,
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                            color: AppColors.tealLedger,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  key: const Key('review_queue_search_input'),
                  controller: _searchController,
                  onChanged: notifier.setKeyword,
                  decoration: InputDecoration(
                    hintText: appTr('Tìm mã LAR..., LDG..., lý do...'),
                    hintStyle: const TextStyle(
                      fontSize: 13.5,
                      color: Color(0xFF8B716E),
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      size: 19,
                      color: Color(0xFF58413F),
                    ),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            tooltip: appTr('Xóa từ khóa'),
                            onPressed: () {
                              _searchController.clear();
                              notifier.setKeyword('');
                            },
                            icon: const Icon(Icons.close, size: 18),
                          )
                        : null,
                    filled: true,
                    fillColor: const Color(0xFFFAF9F6),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFDFD8D0)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFDFD8D0)),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: LedgerReviewStatusFilter.values.map((filter) {
                    final selected = state.statusFilter == filter;
                    final count = state.countForFilter(filter);
                    return ChoiceChip(
                      key: Key('review_filter_${filter.name}'),
                      label: Text(
                        '${filter.shortLabel} ($count)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: selected
                              ? Colors.white
                              : const Color(0xFF58413F),
                        ),
                      ),
                      selected: selected,
                      showCheckmark: false,
                      selectedColor: AppColors.primary,
                      backgroundColor: const Color(0xFFFAF9F6),
                      side: BorderSide(
                        color: selected
                            ? AppColors.primary
                            : const Color(0xFFE6DFD8),
                      ),
                      onSelected: (_) => notifier.setStatusFilter(filter),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFEFECE6)),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        appTr('Không có đề xuất nào phù hợp bộ lọc hiện tại.'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: Color(0xFF58413F),
                        ),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = filtered[index];
                      final isSelected =
                          item.requestId == state.selectedRequestId;
                      final isOverdraft =
                          item.approvalStatus ==
                              LedgerAdjustmentStatusEnum.pending &&
                          (state.currentFundBalance +
                                  item.proposedAdjustmentAmount <
                              0);
                      return _QueueItemCard(
                        item: item,
                        isSelected: isSelected,
                        isOverdraft: isOverdraft,
                        onTap: () {
                          notifier.selectRequest(item.requestId);
                          if (!isDesktop) {
                            setState(() => _mobileShowingDetail = true);
                          }
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyDetailCard() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE6DFD8)),
      ),
      child: Center(
        child: Text(
          appTr('Chọn một đề xuất trong hàng chờ để bắt đầu kiểm tra.'),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14.5, color: Color(0xFF58413F)),
        ),
      ),
    );
  }

  Widget _buildDesktopDecisionBar({
    required LedgerAdjustmentRequestModel selected,
    required double currentFundBalance,
    required bool canApprove,
    required bool isSelfProposal,
    required bool isOverdraft,
    required bool isSubmitting,
  }) {
    final canAct = canApprove && !isSelfProposal;
    final helperText = !canApprove
        ? appTr('Phiên chỉ xem — Không có quyền phê duyệt hoặc từ chối.')
        : isSelfProposal
        ? appTr(
            'Nguyên tắc Kiểm soát chéo (Maker-Checker): Bạn là người lập đề xuất này nên không thể tự phê duyệt hoặc từ chối.',
          )
        : isOverdraft
        ? appTr('Không thể phê duyệt do làm âm Quỹ chung; chỉ có thể Từ chối.')
        : appTr(
            'Chọn quyết định kiểm tra để mở hộp thoại xác nhận & ghi ý kiến.',
          );

    return Container(
      key: const Key('desktop_decision_action_bar'),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE6DFD8)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x121A1C1A),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 10,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Text(
              helperText,
              style: TextStyle(
                fontSize: 13,
                fontWeight: (isOverdraft || isSelfProposal)
                    ? FontWeight.bold
                    : FontWeight.normal,
                color: (isOverdraft || isSelfProposal)
                    ? const Color(0xFFBA1A1A)
                    : const Color(0xFF58413F),
              ),
            ),
          ),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                key: const Key('reject_adjustment_button'),
                onPressed: (canAct && !isSubmitting)
                    ? () => _openRejectDialog(selected)
                    : null,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  foregroundColor: const Color(0xFFBA1A1A),
                  side: BorderSide(
                    color: canAct
                        ? const Color(0xFFBA1A1A)
                        : const Color(0xFFDFD8D0),
                    width: 1.8,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.close_rounded, size: 18),
                label: Text(
                  appTr('Từ Chối'),
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
              ),
              ElevatedButton.icon(
                key: const Key('approve_adjustment_button'),
                onPressed: (canAct && !isOverdraft && !isSubmitting)
                    ? () => _openApproveDialog(selected, currentFundBalance)
                    : null,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: const Color(0xFFE3E2E0),
                  disabledForegroundColor: const Color(0xFF8B716E),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.check_rounded, size: 18),
                label: Text(
                  appTr('Phê Duyệt & Ghi Sổ Cái'),
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMobileStickyDecisionBar({
    required LedgerAdjustmentRequestModel selected,
    required double currentFundBalance,
    required bool canApprove,
    required bool isSelfProposal,
    required bool isOverdraft,
    required bool isSubmitting,
    bool useBottomSafeArea = true,
  }) {
    final canAct = canApprove && !isSelfProposal;
    return Container(
      key: const Key('mobile_decision_action_bar'),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
        boxShadow: AppShadows.cardShadow,
      ),
      child: SafeArea(
        top: false,
        bottom: useBottomSafeArea,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isSelfProposal) ...[
              Padding(
                key: Key('maker_checker_self_proposal_notice'),
                padding: EdgeInsets.only(bottom: 8),
                child: Text(
                  appTr(
                    'Maker-Checker: Người lập đề xuất không thể tự phê duyệt hoặc từ chối.',
                  ),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.danger,
                  ),
                ),
              ),
            ],
            Row(
              children: [
                OutlinedButton(
                  key: const Key('reject_adjustment_button'),
                  onPressed: (canAct && !isSubmitting)
                      ? () => _openRejectDialog(selected)
                      : null,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    foregroundColor: AppColors.danger,
                    side: BorderSide(
                      color: canAct ? AppColors.danger : AppColors.borderStrong,
                      width: 1.8,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    appTr('Từ Chối'),
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    key: const Key('approve_adjustment_button'),
                    onPressed: (canAct && !isOverdraft && !isSubmitting)
                        ? () => _openApproveDialog(selected, currentFundBalance)
                        : null,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: AppColors.surfaceHover,
                      disabledForegroundColor: AppColors.inkMuted,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      appTr('Phê Duyệt & Ghi Sổ Cái'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _QueueItemCard extends StatelessWidget {
  final LedgerAdjustmentRequestModel item;
  final bool isSelected;
  final bool isOverdraft;
  final VoidCallback onTap;

  const _QueueItemCard({
    required this.item,
    required this.isSelected,
    required this.isOverdraft,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final amtColor = item.proposedAdjustmentAmount >= 0
        ? AppColors.tealLedger
        : AppColors.danger;
    final shortStatus = switch (item.approvalStatus) {
      LedgerAdjustmentStatusEnum.pending => appTr('Chờ duyệt'),
      LedgerAdjustmentStatusEnum.approved => appTr('Đã duyệt'),
      LedgerAdjustmentStatusEnum.rejected => appTr('Từ chối'),
    };

    return InkWell(
      key: Key('queue_item_${item.requestId}'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primarySoft : AppColors.canvas,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 1.6 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.requestId,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: AppTypography.monoFamily,
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1C1A),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: item.approvalStatus.badgeBackgroundColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: item.approvalStatus.badgeBorderColor,
                    ),
                  ),
                  child: Text(
                    shortStatus,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: item.approvalStatus.badgeTextColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.originalTransactionId,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: AppTypography.monoFamily,
                      fontSize: 12,
                      color: Color(0xFF58413F),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    formatSignedLedgerVnd(item.proposedAdjustmentAmount),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppTypography.monoFamily,
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: amtColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              item.adjustmentReason,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                color: Color(0xFF1A1C1A),
                height: 1.35,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.proposedByAccountId,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF58413F),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                if (isOverdraft)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Text(
                      appTr('Âm quỹ'),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFBA1A1A),
                      ),
                    ),
                  )
                else
                  Text(
                    AppFormatters.formatDate(item.createdAt.toLocal()),
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF58413F),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
