// ignore_for_file: deprecated_member_use

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/security/rbac_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/vietnamese_money_converter.dart';
import '../../../../core/widgets/error_message_box.dart';
import '../../../../core/widgets/heritage_card.dart';
import '../../../../core/widgets/vnd_amount_input.dart';
import '../../../../core/widgets/text_editing_dialog.dart';
import '../../../../core/widgets/heritage_shell_scope.dart';
import '../../../event/presentation/providers/event_providers.dart';
import '../../../genealogy/data/models/branch_models.dart';
import '../../../genealogy/presentation/providers/genealogy_providers.dart';
import '../../../shared/presentation/widgets/heritage_nav_bar.dart';
import '../../data/models/contribution_models.dart';
import '../providers/contribution_ui_provider.dart';
import '../services/contribution_pdf_service.dart';
import '../widgets/electronic_receipt_dialog.dart';

import '../../../../core/l10n/app_translator.dart';

/// Task #71: Giao diện Bàn Tiếp Nhận Đóng Góp của Thủ Quỹ (TiepNhanDongGopUI).
/// Chuẩn hóa theo tiêu chuẩn Warm Editorial Heritage & UI/UX Pro Max:
/// - Tone màu di sản: Đỏ son (#8B1E1E), Vàng kim (#D4A017), Xanh ngọc (#2E8B43), Giấy ngà (#FAF9F6).
/// - Bảng Sổ Cái Đối Soát phân cấp thích ứng (Responsive Ledger Table) trên Desktop & Cards trên Mobile.
/// - Trợ lý đọc số tiền bằng chữ thời gian thực chống nhầm lẫn khi nhập liệu.
/// - Bảng chỉ số tài chính 4 thẻ với tỷ lệ tương phản cao đạt chuẩn WCAG AA/AAA.
class ReceiveContributionScreen extends ConsumerStatefulWidget {
  const ReceiveContributionScreen({super.key});

  @override
  ConsumerState<ReceiveContributionScreen> createState() =>
      _ReceiveContributionScreenState();
}

class _ReceiveContributionScreenState
    extends ConsumerState<ReceiveContributionScreen> {
  final currencyFormatter = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
  final _searchController = TextEditingController();
  String _keyword = '';
  String _selectedFilter =
      'all'; // 'all', 'cash', 'bank_transfer', 'in_kind', 'pending'
  String? _selectedEventId; // Lọc danh sách theo sự kiện / kỳ lễ giỗ

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(eventListProvider.notifier).loadEvents();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final uiState = ref.watch(contributionUiProvider);
    final events = ref.watch(eventListProvider).events;
    final canManageContributions = _selectedEventId != null
        ? ref.watch(canManageContributionEventProvider(_selectedEventId!))
        : events.any(
            (event) =>
                ref.watch(canManageContributionEventProvider(event.eventId)),
          );
    final filteredCash = _getFilteredCash(uiState.cashReceipts);
    final filteredInKind = _getFilteredInKind(uiState.inKindReceipts);
    final totalTransactions = filteredCash.length + filteredInKind.length;
    final isDesktop = MediaQuery.of(context).size.width >= 960;

    return Scaffold(
      backgroundColor: HeritageShellScope.scaffoldBackgroundColor(context),
      appBar: HeritageShellScope.appBarOrNull(
        context,
        const HeritageNavBar(currentRoute: '/contributions'),
      ),
      bottomNavigationBar: const HeritageBottomNavBar(
        currentRoute: '/contributions',
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          isDesktop ? AppSpacing.lg : AppSpacing.md,
          20,
          isDesktop ? AppSpacing.lg : AppSpacing.md,
          isDesktop ? 48 : 110,
        ),
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 1240),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Banner Sự Kiện & Nút Tiếp Nhận Nhanh
                _buildEventBanner(
                  context,
                  canManageContributions: canManageContributions,
                ),
                const SizedBox(height: 18),

                // 4 Thẻ chỉ số tổng kết tài chính sự kiện
                if (uiState.errorMessage case final message?)
                  ListTile(
                    title: Text(message),
                    trailing: TextButton(
                      onPressed: () => ref
                          .read(contributionUiProvider.notifier)
                          .fetchFromBackend(),
                      child: Text(appTr('Thử lại')),
                    ),
                  ),
                _buildStatCards(uiState, isDesktop),
                const SizedBox(height: 20),

                // Bảng Sổ Cái Giao Dịch kèm Bộ lọc & Tìm kiếm thời gian thực
                _buildTransactionSection(
                  uiState: uiState,
                  filteredCash: filteredCash,
                  filteredInKind: filteredInKind,
                  totalTransactions: totalTransactions,
                  isDesktop: isDesktop,
                  canManageContributions: canManageContributions,
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: (isDesktop || !canManageContributions)
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _showAddContributionModal(context),
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 4,
              icon: const Icon(Icons.add_circle_outline, size: 22),
              label: Text(
                appTr('Lập Phiếu Mới'),
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
            ),
    );
  }

  List<ElectronicReceiptDto> _getFilteredCash(List<ElectronicReceiptDto> list) {
    if (_selectedFilter == 'in_kind' ||
        _selectedFilter == 'pending' ||
        _selectedFilter == 'consumed' ||
        _selectedFilter == 'returned') {
      return [];
    }
    return list.where((r) {
      if (_selectedEventId != null &&
          _selectedEventId!.isNotEmpty &&
          r.eventId != _selectedEventId) {
        return false;
      }
      if (_selectedFilter == 'cash' && r.paymentMethod != PaymentMethod.Cash) {
        return false;
      }
      if (_selectedFilter == 'bank_transfer' &&
          r.paymentMethod != PaymentMethod.BankTransfer) {
        return false;
      }
      if (_keyword.isEmpty) return true;
      final q = _keyword.toLowerCase();
      final payer = (r.payerMemberName ?? r.payerMemberId).toLowerCase();
      return r.receiptNumber.toLowerCase().contains(q) || payer.contains(q);
    }).toList();
  }

  List<InKindElectronicReceiptDto> _getFilteredInKind(
    List<InKindElectronicReceiptDto> list,
  ) {
    if (_selectedFilter == 'cash' || _selectedFilter == 'bank_transfer') {
      return [];
    }
    return list.where((r) {
      if (_selectedEventId != null &&
          _selectedEventId!.isNotEmpty &&
          r.eventId != _selectedEventId) {
        return false;
      }
      if (_selectedFilter == 'pending' &&
          r.processingStatus != InKindProcessingStatus.Pending) {
        return false;
      }
      if (_selectedFilter == 'consumed' &&
          r.processingStatus != InKindProcessingStatus.Consumed) {
        return false;
      }
      if (_selectedFilter == 'returned' &&
          r.processingStatus != InKindProcessingStatus.Returned) {
        return false;
      }
      if (_keyword.isEmpty) return true;
      final q = _keyword.toLowerCase();
      final payer = (r.payerMemberName ?? r.payerMemberId).toLowerCase();
      final item = r.itemName.toLowerCase();
      return r.receiptNumber.toLowerCase().contains(q) ||
          payer.contains(q) ||
          item.contains(q);
    }).toList();
  }

  Widget _buildEventBanner(
    BuildContext context, {
    bool canManageContributions = true,
  }) {
    final session = ref.watch(dualRbacSessionProvider);
    final canApproveLedger = session.canApproveLedgerAdjustment;
    final canProposeDisbursement = session.canProposeCommonFundDisbursement;
    final canReviewDisbursement = session.canReviewCommonFundDisbursement;

    Widget buildShortcutPill({
      required VoidCallback onPressed,
      required IconData icon,
      required String label,
      Color iconColor = AppColors.primary,
    }) {
      return OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 16, color: iconColor),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.ink,
          backgroundColor: AppColors.surface,
          side: const BorderSide(color: AppColors.border),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          minimumSize: const Size(0, 38),
          textStyle: const TextStyle(
            fontFamily: AppTypography.sans,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
        ),
      );
    }

    return HeritageCard(
      padding: const EdgeInsets.all(20),
      backgroundColor: AppColors.surface,
      borderColor: AppColors.gold,
      topAccentColor: AppColors.gold,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final infoColumn = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3.5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(AppRadius.full),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircleAvatar(
                          radius: 3.5,
                          backgroundColor: AppColors.primary,
                        ),
                        SizedBox(width: 5),
                        Text(
                          appTr('KỲ LỄ ĐANG DIỄN RA'),
                          style: TextStyle(
                            fontFamily: AppTypography.sans,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    appTr('Hạch toán tự động qua VietQR & Sổ cái'),
                    style: TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                appTr('Bàn Tiếp Nhận Đóng Góp & Sổ Cái'),
                style: TextStyle(
                  fontFamily: AppTypography.serif,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 8),
              Consumer(
                builder: (context, ref, _) {
                  final eventState = ref.watch(eventListProvider);
                  final events = eventState.events;
                  return Container(
                    constraints: const BoxConstraints(maxWidth: 460),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      border: Border.all(color: AppColors.gold, width: 1.2),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String?>(
                        menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
                        borderRadius: AppTheme.dropdownBorderRadius,
                        dropdownColor: AppColors.surface,
                        style: AppTheme.dropdownTextStyle,
                        icon: AppTheme.dropdownIcon,
                        isExpanded: true,
                        value: _selectedEventId,
                        hint: Text(
                          appTr('Tất cả sự kiện / kỳ lễ giỗ'),
                          style: TextStyle(
                            fontFamily: AppTypography.sans,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                        items: [
                          DropdownMenuItem<String?>(
                            value: null,
                            child: Text(
                              appTr('Toàn bộ sự kiện (Không lọc theo sự kiện)'),
                              style: TextStyle(
                                fontFamily: AppTypography.sans,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          ...events.map(
                            (ev) => DropdownMenuItem<String?>(
                              value: ev.eventId,
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      ev.eventName,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontFamily: AppTypography.sans,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.ink,
                                      ),
                                    ),
                                  ),
                                  if (ev.status == 'ONGOING' ||
                                      ev.status == 'Ongoing')
                                    Container(
                                      margin: const EdgeInsets.only(left: 6),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.emeraldSoft,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        appTr('Đang diễn ra'),
                                        style: TextStyle(
                                          fontFamily: AppTypography.sans,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.emerald,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                        onChanged: (val) {
                          setState(() => _selectedEventId = val);
                        },
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 6),
              Text(
                appTr(
                  'Bàn tiếp nhận Thủ quỹ: Đối soát tức thì, tự động xuất biên lai điện tử và lưu cố định vào sổ quỹ.',
                ),
                style: TextStyle(
                  fontFamily: AppTypography.sans,
                  fontSize: 13,
                  color: AppColors.inkSecondary,
                  height: 1.4,
                ),
              ),
            ],
          );

          final primaryActions = Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (canManageContributions)
                ElevatedButton.icon(
                  onPressed: () => _showAddContributionModal(context),
                  icon: const Icon(Icons.post_add, size: 18),
                  label: Text(appTr('Tiếp Nhận Tại Bàn')),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                  ),
                ),
              OutlinedButton.icon(
                onPressed: () => context.push('/contributions/online'),
                icon: const Icon(Icons.qr_code_2, size: 18),
                label: Text(appTr('Đóng Góp VietQR')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.goldText,
                  backgroundColor: AppColors.goldSoft,
                  side: const BorderSide(color: AppColors.gold, width: 1.3),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                ),
              ),
              if (canManageContributions)
                OutlinedButton.icon(
                  onPressed: () => context.pushNamed(
                    'bank-reconciliation',
                    queryParameters: {
                      if (_selectedEventId != null)
                        'eventId': _selectedEventId!,
                    },
                  ),
                  icon: const Icon(Icons.rule, size: 18),
                  label: Text(appTr('Đối soát chuyển khoản')),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.emerald,
                    backgroundColor: AppColors.emeraldSoft,
                    side: const BorderSide(color: AppColors.emerald),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                  ),
                ),
              OutlinedButton.icon(
                onPressed: () => context.push('/finance/ledger'),
                icon: const Icon(Icons.verified_user_outlined, size: 18),
                label: Text(appTr('Sổ Cái Quỹ Chung (SHA-256)')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  backgroundColor: AppColors.primarySoft,
                  side: const BorderSide(color: AppColors.primary),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                ),
              ),
              buildShortcutPill(
                onPressed: () => context.push('/contributions/my-history'),
                icon: Icons.history_edu,
                label: appTr('Đóng Góp Của Tôi'),
              ),
            ],
          );

          final shortcutPills = <Widget>[
            if (session.canViewContributionsListReport)
              buildShortcutPill(
                onPressed: () => context.pushNamed(
                  'contributions-list-report',
                  queryParameters: {
                    if (_selectedEventId != null &&
                        _selectedEventId!.isNotEmpty)
                      'eventId': _selectedEventId!,
                  },
                ),
                icon: Icons.auto_stories_outlined,
                label: appTr('Bảng kê đóng góp'),
                iconColor: AppColors.goldText,
              ),
            if (session.canViewBranchContributionsReport)
              buildShortcutPill(
                onPressed: () => context.pushNamed(
                  'branch-contributions-report',
                  queryParameters: {
                    if (_selectedEventId != null &&
                        _selectedEventId!.isNotEmpty)
                      'eventId': _selectedEventId!,
                  },
                ),
                icon: Icons.account_tree_outlined,
                label: appTr('Báo Cáo Theo Nhánh'),
                iconColor: AppColors.goldText,
              ),
            if (session.canViewFinancialVouchersReport)
              buildShortcutPill(
                onPressed: () => context.pushNamed(
                  'financial-vouchers-report',
                  queryParameters: {
                    if (_selectedEventId != null &&
                        _selectedEventId!.isNotEmpty)
                      'eventId': _selectedEventId!,
                  },
                ),
                icon: Icons.receipt_long_outlined,
                label: appTr('Chứng Từ Tài Chính'),
                iconColor: AppColors.goldText,
              ),
            if (session.canViewAnnualFundFlowReport)
              buildShortcutPill(
                onPressed: () => context.pushNamed('annual-fund-flow-report'),
                icon: Icons.monitor_heart_outlined,
                label: appTr('Sức Khỏe Tài Chính'),
                iconColor: AppColors.goldText,
              ),
            if (session.canPerformAnnualLedgerAudit)
              buildShortcutPill(
                onPressed: () => context.push('/finance/ledger/annual-audit'),
                icon: Icons.assignment_turned_in_outlined,
                label: appTr('Kiểm kê quỹ hằng năm'),
              ),
            if (session.canAccessLedgerAdjustmentProposal)
              buildShortcutPill(
                onPressed: () =>
                    context.push('/finance/ledger/propose-adjustment'),
                icon: Icons.balance_outlined,
                label: appTr('Đề xuất điều chỉnh sổ quỹ'),
              ),
            if (canApproveLedger)
              buildShortcutPill(
                onPressed: () =>
                    context.push('/finance/ledger/review-adjustments'),
                icon: Icons.verified_user_outlined,
                label: appTr('Duyệt điều chỉnh sổ quỹ'),
                iconColor: AppColors.goldText,
              ),
            if (canProposeDisbursement)
              buildShortcutPill(
                onPressed: () => context.push('/finance/disbursements/propose'),
                icon: Icons.request_quote_outlined,
                label: appTr('Đề xuất chi quỹ chung'),
              ),
            if (canReviewDisbursement)
              buildShortcutPill(
                onPressed: () => context.push('/finance/disbursements/review'),
                icon: Icons.lock_outline_rounded,
                label: appTr('Ký duyệt chi quỹ chung'),
                iconColor: AppColors.goldText,
              ),
          ];

          final shortcutsStrip = shortcutPills.isEmpty
              ? null
              : Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        appTr('BÁO CÁO MINH BẠCH & PHÊ DUYỆT QUỸ'),
                        style: TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                          color: AppColors.inkMuted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(spacing: 8, runSpacing: 8, children: shortcutPills),
                    ],
                  ),
                );

          final headerIcon = Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: AppColors.heroGradient,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.goldBright, width: 1.2),
              boxShadow: AppShadows.cardShadow,
            ),
            child: const Icon(
              Icons.celebration,
              color: AppColors.goldBright,
              size: 28,
            ),
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  headerIcon,
                  SizedBox(width: constraints.maxWidth >= 700 ? 16 : 12),
                  Expanded(child: infoColumn),
                ],
              ),
              const SizedBox(height: 16),
              primaryActions,
              if (shortcutsStrip != null) ...[
                const SizedBox(height: 12),
                shortcutsStrip,
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildStatCards(ContributionUiState uiState, bool isDesktop) {
    bool matchesEvent(String eventId) =>
        _selectedEventId == null || _selectedEventId == eventId;
    final cash = uiState.cashReceipts.where(
      (receipt) => matchesEvent(receipt.eventId),
    );
    final inKind = uiState.inKindReceipts.where(
      (receipt) => matchesEvent(receipt.eventId),
    );
    final bankTransfers = cash.where(
      (receipt) => receipt.paymentMethod == PaymentMethod.BankTransfer,
    );
    final pendingCount = inKind
        .where(
          (receipt) =>
              receipt.processingStatus == InKindProcessingStatus.Pending,
        )
        .length;
    final cards = [
      _statCard(
        title: appTr('TỔNG THU TIỀN MẶT / CK'),
        value: currencyFormatter.format(
          cash.fold<double>(0, (total, receipt) => total + receipt.amount),
        ),
        subtitle: appTr('${cash.length} lượt đóng góp đã ghi nhận'),
        footerBadge: appTr(
          '${cash.where((receipt) => receipt.paymentMethod == PaymentMethod.Cash).length} lượt tiền mặt',
        ),
        footerIcon: Icons.payments_outlined,
        icon: Icons.payments,
        color: AppColors.emerald,
        isCompact: !isDesktop,
      ),
      _statCard(
        title: appTr('CHUYỂN KHOẢN'),
        value: currencyFormatter.format(
          bankTransfers.fold<double>(
            0,
            (total, receipt) => total + receipt.amount,
          ),
        ),
        subtitle: appTr('${bankTransfers.length} giao dịch chuyển khoản'),
        icon: Icons.qr_code_2,
        color: AppColors.primary,
        isCompact: !isDesktop,
      ),
      _statCard(
        title: appTr('HIỆN VẬT ĐÓNG GÓP (QUY ĐỔI)'),
        value: currencyFormatter.format(
          inKind.fold<double>(
            0,
            (total, receipt) => total + receipt.convertedMonetaryValue,
          ),
        ),
        subtitle: appTr('${inKind.length} hiện vật đã tiếp nhận'),
        icon: Icons.inventory_2,
        color: AppColors.amber,
        footerBadge: appTr(
          '${uiState.clanAssets.length} món trong kho từ đường',
        ),
        footerIcon: Icons.account_balance,
        isCompact: !isDesktop,
      ),
      _statCard(
        title: appTr('HIỆN VẬT CHỜ XỬ LÝ VÒNG ĐỜI'),
        value: appTr('$pendingCount hiện vật'),
        subtitle: appTr('Cần phân loại: Dùng cho sự kiện / Nhập kho'),
        icon: Icons.pending_actions,
        color: pendingCount > 0 ? AppColors.danger : AppColors.emerald,
        footerBadge: pendingCount > 0
            ? appTr('Cần xử lý sau đại lễ')
            : appTr('Đã phân loại xong'),
        footerIcon: Icons.schedule,
        isAlert: pendingCount > 0,
        isCompact: !isDesktop,
      ),
    ];

    if (isDesktop) {
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < cards.length; i++) ...[
              Expanded(child: cards[i]),
              if (i < cards.length - 1) const SizedBox(width: 12),
            ],
          ],
        ),
      );
    }

    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: cards[0]),
              const SizedBox(width: 10),
              Expanded(child: cards[1]),
            ],
          ),
        ),
        const SizedBox(height: 10),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: cards[2]),
              const SizedBox(width: 10),
              Expanded(child: cards[3]),
            ],
          ),
        ),
      ],
    );
  }

  Widget _statCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
    String? footerBadge,
    IconData? footerIcon,
    bool isAlert = false,
    bool isCompact = false,
  }) {
    return HeritageCard(
      padding: EdgeInsets.all(isCompact ? 13 : 16),
      topAccentColor: color,
      borderColor: isAlert ? AppColors.danger.withValues(alpha: 0.45) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      title.toUpperCase(),
                      style: const TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                        color: AppColors.inkMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Icon(icon, color: color, size: 16),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.mono(
                  fontSize: isCompact ? 15.5 : 18.5,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(
                  fontFamily: AppTypography.sans,
                  fontSize: 11.5,
                  color: AppColors.inkSecondary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
          if (footerBadge != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(AppRadius.full),
                border: Border.all(color: color.withValues(alpha: 0.25)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(footerIcon, size: 12, color: color),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      footerBadge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTransactionSection({
    required ContributionUiState uiState,
    required List<ElectronicReceiptDto> filteredCash,
    required List<InKindElectronicReceiptDto> filteredInKind,
    required int totalTransactions,
    required bool isDesktop,
    bool canManageContributions = true,
  }) {
    final cashCount = uiState.cashReceipts
        .where((r) => r.paymentMethod == PaymentMethod.Cash)
        .length;
    final vietqrCount = uiState.cashReceipts
        .where((r) => r.paymentMethod == PaymentMethod.BankTransfer)
        .length;
    final inKindCount = uiState.inKindReceipts.length;
    final pendingCount = filteredInKind
        .where(
          (receipt) =>
              receipt.processingStatus == InKindProcessingStatus.Pending,
        )
        .length;

    return HeritageCard(
      padding: EdgeInsets.zero,
      child: LayoutBuilder(
        builder: (context, box) {
          final wideHeader = box.maxWidth >= 700;
          final wideTable = box.maxWidth >= 900;

          final titleBlock = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                appTr('Sổ Cái Đối Soát Đóng Góp Sự Kiện'),
                style: TextStyle(
                  fontFamily: AppTypography.serif,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                  letterSpacing: -0.2,
                ),
              ),
              SizedBox(height: 3),
              Text(
                appTr(
                  'Danh sách ghi nhận các khoản đóng góp bằng tiền mặt, chuyển khoản và hiện vật.',
                ),
                style: TextStyle(
                  fontFamily: AppTypography.sans,
                  fontSize: 13,
                  color: AppColors.inkSecondary,
                ),
              ),
            ],
          );

          final buttonsWrap = Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: () async {
                  try {
                    final cashToExport = filteredCash.isNotEmpty
                        ? filteredCash
                        : uiState.cashReceipts;
                    final inKindToExport = filteredInKind.isNotEmpty
                        ? filteredInKind
                        : uiState.inKindReceipts;
                    await ContributionPdfService.exportLedgerPdf(
                      eventName:
                          ref
                              .read(eventListProvider)
                              .events
                              .where(
                                (event) => event.eventId == _selectedEventId,
                              )
                              .firstOrNull
                              ?.eventName ??
                          appTr('Tất cả sự kiện'),
                      clanName: ref
                          .read(clanBankingInfoProvider)
                          .value
                          ?.clanName,
                      cashReceipts: cashToExport,
                      inKindReceipts: inKindToExport,
                    );
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(formatErrorMessage(e)),
                          backgroundColor: AppColors.danger,
                        ),
                      );
                    }
                  }
                },
                icon: const Icon(Icons.download, size: 16),
                label: Text(appTr('Xuất Sổ Cái PDF')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.emerald,
                  side: const BorderSide(color: AppColors.emerald),
                  minimumSize: const Size(0, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                ),
              ),
              if (canManageContributions)
                ElevatedButton.icon(
                  onPressed: () => _showAddContributionModal(context),
                  icon: const Icon(Icons.add_circle_outline, size: 18),
                  label: Text(appTr('Lập Phiếu Đóng Góp Mới')),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 42),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    elevation: 1,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                  ),
                ),
            ],
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.all(wideHeader ? 20 : 16),
                child: wideHeader
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(child: titleBlock),
                          const SizedBox(width: 12),
                          buttonsWrap,
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          titleBlock,
                          const SizedBox(height: 12),
                          buttonsWrap,
                        ],
                      ),
              ),
              const Divider(height: 1, color: AppColors.border),

              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: wideHeader ? 20 : 16,
                  vertical: 14,
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() => _keyword = val.trim()),
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 13.5,
                    color: AppColors.ink,
                  ),
                  decoration: InputDecoration(
                    hintText: appTr(
                      'Tìm theo tên con cháu, mã phiếu thu (PT-...) hoặc tên hiện vật...',
                    ),
                    hintStyle: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 13,
                      color: AppColors.inkMuted,
                    ),
                    prefixIcon: const Icon(
                      Icons.search,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    suffixIcon: _keyword.isNotEmpty
                        ? IconButton(
                            icon: const Icon(
                              Icons.clear,
                              size: 18,
                              color: AppColors.inkSecondary,
                            ),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _keyword = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.surfaceSubtle,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      borderSide: const BorderSide(
                        color: AppColors.primary,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),

              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(
                  horizontal: wideHeader ? 20 : 16,
                  vertical: 2,
                ),
                child: Row(
                  children: [
                    _buildFilterChip(
                      appTr('Tất cả'),
                      'all',
                      uiState.cashReceipts.length +
                          uiState.inKindReceipts.length,
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(appTr('Tiền mặt'), 'cash', cashCount),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      appTr('Chuyển khoản'),
                      'bank_transfer',
                      vietqrCount,
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      appTr('Hiện vật dâng lễ'),
                      'in_kind',
                      inKindCount,
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      appTr('Chờ xử lý cỗ/kho'),
                      'pending',
                      pendingCount,
                      isWarning: pendingCount > 0,
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      appTr('Đã dùng cho sự kiện'),
                      'consumed',
                      uiState.consumedInKindCount,
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      appTr('Đã hoàn trả'),
                      'returned',
                      uiState.returnedInKindCount,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const Divider(height: 1, color: AppColors.border),

              if (totalTransactions == 0)
                Padding(
                  padding: const EdgeInsets.all(36),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceSubtle,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Icon(
                          Icons.search_off,
                          size: 38,
                          color: AppColors.inkMuted,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        _keyword.isNotEmpty
                            ? appTr(
                                'Không tìm thấy khoản đóng góp nào khớp với "$_keyword"',
                              )
                            : appTr(
                                'Không có giao dịch nào trong phân loại này',
                              ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (_keyword.isNotEmpty || _selectedFilter != 'all')
                        OutlinedButton.icon(
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              _keyword = '';
                              _selectedFilter = 'all';
                            });
                          },
                          icon: const Icon(Icons.refresh, size: 16),
                          label: Text(appTr('Xóa bộ lọc để xem tất cả')),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            side: const BorderSide(color: AppColors.primary),
                          ),
                        ),
                    ],
                  ),
                ),

              if (totalTransactions > 0)
                if (wideTable)
                  _buildDesktopLedgerTable(filteredCash, filteredInKind)
                else
                  _buildMobileLedgerCards(filteredCash, filteredInKind),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFilterChip(
    String label,
    String key,
    int count, {
    bool isWarning = false,
  }) {
    final isSelected = _selectedFilter == key;
    return ChoiceChip(
      label: Text('$label ($count)'),
      selected: isSelected,
      onSelected: (_) => setState(() => _selectedFilter = key),
      checkmarkColor: isWarning ? AppColors.danger : Colors.white,
      selectedColor: isWarning ? AppColors.dangerSoft : AppColors.primary,
      backgroundColor: AppColors.canvas,
      labelStyle: TextStyle(
        fontFamily: AppTypography.sans,
        fontSize: 12.5,
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
        color: isSelected
            ? (isWarning ? AppColors.danger : Colors.white)
            : AppColors.inkSecondary,
      ),
      side: BorderSide(
        color: isSelected
            ? (isWarning ? AppColors.danger : AppColors.primary)
            : AppColors.border,
        width: 1.0,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
    );
  }

  // Bảng Sổ Cái Chuẩn Desktop (Sơn Mài & Hoàng Kim)
  Widget _buildDesktopLedgerTable(
    List<ElectronicReceiptDto> cashList,
    List<InKindElectronicReceiptDto> inKindList,
  ) {
    const headerStyle = TextStyle(
      fontFamily: AppTypography.sans,
      fontSize: 11,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.5,
      color: AppColors.inkMuted,
    );
    return Column(
      children: [
        Container(
          color: AppColors.surfaceSubtle,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(
            children: [
              SizedBox(
                width: 150,
                child: Text(appTr('MÃ GD / NGÀY'), style: headerStyle),
              ),
              Expanded(
                flex: 4,
                child: Text(appTr('NGƯỜI NỘP / NỘI DUNG'), style: headerStyle),
              ),
              Expanded(
                flex: 3,
                child: Text(appTr('HÌNH THỨC'), style: headerStyle),
              ),
              SizedBox(
                width: 160,
                child: Text(
                  appTr('SỐ TIỀN / QUY ĐỔI'),
                  textAlign: TextAlign.right,
                  style: headerStyle,
                ),
              ),
              SizedBox(
                width: 180,
                child: Text(
                  appTr('TRẠNG THÁI'),
                  textAlign: TextAlign.center,
                  style: headerStyle,
                ),
              ),
              SizedBox(
                width: 120,
                child: Text(
                  appTr('TÁC VỤ'),
                  textAlign: TextAlign.center,
                  style: headerStyle,
                ),
              ),
            ],
          ),
        ),
        ...cashList.map((r) => _buildDesktopCashRow(r)),
        ...inKindList.map((r) => _buildDesktopInKindRow(r)),
      ],
    );
  }

  Widget _buildDesktopCashRow(ElectronicReceiptDto r) {
    final isVietQr = r.paymentMethod == PaymentMethod.BankTransfer;
    final initials = _getInitials(r.payerMemberName ?? r.payerMemberId);
    final dateStr = DateFormat('dd/MM/yyyy HH:mm')
        .format(r.contributionDate ?? DateTime.now());

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 150,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  r.receiptNumber,
                  style: AppTypography.mono(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: AppColors.primary,
                  ),
                ),
                Text(
                  dateStr,
                  style: AppTypography.mono(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 4,
            child: Row(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: AppColors.primarySoft,
                  child: Text(
                    initials,
                    style: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.payerMemberName ?? r.payerMemberId,
                        style: const TextStyle(
                          fontFamily: AppTypography.sans,
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          color: AppColors.ink,
                        ),
                      ),
                      Text(
                        'ID: ${r.payerMemberId}',
                        style: AppTypography.mono(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3.5,
                ),
                decoration: BoxDecoration(
                  color: isVietQr
                      ? AppColors.primarySoft
                      : AppColors.emeraldSoft,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  border: Border.all(
                    color: (isVietQr ? AppColors.primary : AppColors.emerald)
                        .withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isVietQr ? Icons.qr_code_2 : Icons.payments,
                      size: 13,
                      color: isVietQr ? AppColors.primary : AppColors.emerald,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        r.paymentMethod.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: isVietQr
                              ? AppColors.primary
                              : AppColors.emerald,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(
            width: 160,
            child: Align(
              alignment: Alignment.centerRight,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.emeraldSoft,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  border: Border.all(
                    color: AppColors.emerald.withValues(alpha: 0.3),
                  ),
                ),
                child: Text(
                  '+ ${currencyFormatter.format(r.amount)}',
                  style: AppTypography.mono(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: AppColors.emerald,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 180,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3.5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.emeraldSoft,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  border: Border.all(
                    color: AppColors.emerald.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_circle,
                      size: 12,
                      color: AppColors.emerald,
                    ),
                    SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        appTr('Đã hoàn tất'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.emerald,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(
            width: 120,
            child: Center(
              child: SizedBox(
                width: 104,
                height: 32,
                child: OutlinedButton.icon(
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (_) => ElectronicReceiptDialog(cashReceipt: r),
                    );
                  },
                  icon: const Icon(Icons.receipt_long, size: 14),
                  label: Text(appTr('Xem Phiếu')),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.borderStrong),
                    backgroundColor: AppColors.canvas,
                    padding: EdgeInsets.zero,
                    textStyle: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.sm),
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

  Widget _buildDesktopInKindRow(InKindElectronicReceiptDto r) {
    final initials = _getInitials(r.payerMemberName ?? r.payerMemberId);
    final isPending = r.processingStatus == InKindProcessingStatus.Pending;
    final dateStr = r.contributionDate != null
        ? DateFormat('dd/MM/yyyy HH:mm').format(r.contributionDate!)
        : '12/03/2026 09:14';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 150,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  r.receiptNumber,
                  style: AppTypography.mono(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: AppColors.primary,
                  ),
                ),
                Text(
                  dateStr,
                  style: AppTypography.mono(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 4,
            child: Row(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: AppColors.amberSoft,
                  child: Text(
                    initials,
                    style: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.amber,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${r.itemName} (${r.quantity} ${r.unit})',
                        style: const TextStyle(
                          fontFamily: AppTypography.sans,
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          color: AppColors.ink,
                        ),
                      ),
                      Text(
                        appTr(
                          'Đóng góp: ${r.payerMemberName ?? r.payerMemberId} • ${r.conversionMethod.displayName}',
                        ),
                        style: const TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 11.5,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3.5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.amberSoft,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  border: Border.all(
                    color: AppColors.amber.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.inventory_2, size: 13, color: AppColors.amber),
                    SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        appTr('Hiện Vật Lễ'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.amber,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(
            width: 160,
            child: Align(
              alignment: Alignment.centerRight,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.amberSoft,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  border: Border.all(
                    color: AppColors.amber.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  '~ ${currencyFormatter.format(r.convertedMonetaryValue)}',
                  style: AppTypography.mono(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: AppColors.amber,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 180,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3.5,
                ),
                decoration: BoxDecoration(
                  color: Color(r.processingStatus.bgColorValue),
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  border: Border.all(
                    color: Color(r.processingStatus.colorValue)
                        .withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isPending ? Icons.schedule : Icons.check_circle,
                      size: 12,
                      color: Color(r.processingStatus.colorValue),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        r.processingStatus.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(r.processingStatus.colorValue),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(
            width: 120,
            child: Center(
              child: SizedBox(
                width: 104,
                height: 32,
                child:
                    isPending &&
                        ref.watch(canManageContributionEventProvider(r.eventId))
                    ? ElevatedButton.icon(
                        onPressed: () => _showProcessLifecycleDialog(r),
                        icon: const Icon(Icons.tune, size: 14),
                        label: Text(appTr('Phân Loại')),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: EdgeInsets.zero,
                          textStyle: const TextStyle(
                            fontFamily: AppTypography.sans,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                          ),
                        ),
                      )
                    : OutlinedButton.icon(
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder: (_) =>
                                ElectronicReceiptDialog(inKindReceipt: r),
                          );
                        },
                        icon: const Icon(Icons.receipt_long, size: 14),
                        label: Text(appTr('Xem Phiếu')),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.borderStrong),
                          backgroundColor: AppColors.canvas,
                          padding: EdgeInsets.zero,
                          textStyle: const TextStyle(
                            fontFamily: AppTypography.sans,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.sm),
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

  // Danh sách dạng Cards cho thiết bị nhỏ / Mobile (không tràn viền)
  Widget _buildMobileLedgerCards(
    List<ElectronicReceiptDto> cashList,
    List<InKindElectronicReceiptDto> inKindList,
  ) {
    return Column(
      children: [
        if (cashList.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: AppColors.surfaceSubtle,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    appTr('KHOẢN ĐÓNG GÓP TIỀN MẶT / CHUYỂN KHOẢN'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  appTr('${cashList.length} khoản'),
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
          ...cashList.map((r) => _buildCashReceiptTile(r)),
        ],
        if (inKindList.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: AppColors.surfaceSubtle,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    appTr('HIỆN VẬT ĐÓNG GÓP (DÂNG LỄ & TÀI SẢN)'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                      color: AppColors.amber,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  appTr('${inKindList.length} hiện vật'),
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
          ...inKindList.map((r) => _buildInKindReceiptTile(r)),
        ],
      ],
    );
  }

  Widget _buildCashReceiptTile(ElectronicReceiptDto receipt) {
    final isVietQr = receipt.paymentMethod == PaymentMethod.BankTransfer;
    final dateFormatted = DateFormat('dd/MM/yyyy HH:mm')
        .format(receipt.contributionDate ?? DateTime.now());
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: isVietQr
                      ? AppColors.primarySoft
                      : AppColors.emeraldSoft,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Icon(
                  isVietQr ? Icons.qr_code_2 : Icons.payments,
                  color: isVietQr ? AppColors.primary : AppColors.emerald,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      receipt.receiptNumber,
                      style: AppTypography.mono(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                        color: AppColors.primary,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: isVietQr
                            ? AppColors.primarySoft
                            : AppColors.emeraldSoft,
                        borderRadius: BorderRadius.circular(AppRadius.full),
                        border: Border.all(
                          color:
                              (isVietQr ? AppColors.primary : AppColors.emerald)
                                  .withValues(alpha: 0.3),
                        ),
                      ),
                      child: Text(
                        receipt.paymentMethod.displayName,
                        style: TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: isVietQr
                              ? AppColors.primary
                              : AppColors.emerald,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '+ ${currencyFormatter.format(receipt.amount)}',
                style: AppTypography.mono(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.emerald,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      receipt.payerMemberName ?? receipt.payerMemberId,
                      style: const TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      'ID: ${receipt.payerMemberId} • $dateFormatted',
                      style: const TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 12,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (_) =>
                        ElectronicReceiptDialog(cashReceipt: receipt),
                  );
                },
                icon: const Icon(Icons.receipt_long, size: 15),
                label: Text(appTr('Xem Phiếu')),
                style: OutlinedButton.styleFrom(
                  backgroundColor: AppColors.surfaceSubtle,
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.borderStrong),
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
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

  Widget _buildInKindReceiptTile(InKindElectronicReceiptDto receipt) {
    final isPending =
        receipt.processingStatus == InKindProcessingStatus.Pending;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: AppColors.amberSoft,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: const Icon(
                  Icons.inventory_2,
                  color: AppColors.amber,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      receipt.receiptNumber,
                      style: AppTypography.mono(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                        color: AppColors.primary,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: Color(receipt.processingStatus.bgColorValue),
                        borderRadius: BorderRadius.circular(AppRadius.full),
                        border: Border.all(
                          color: Color(receipt.processingStatus.colorValue)
                              .withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        receipt.processingStatus.displayName,
                        style: TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: Color(receipt.processingStatus.colorValue),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '~ ${currencyFormatter.format(receipt.convertedMonetaryValue)}',
                style: AppTypography.mono(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.amber,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${receipt.itemName} (${receipt.quantity} ${receipt.unit})',
            style: const TextStyle(
              fontFamily: AppTypography.sans,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            appTr(
              'Dâng lễ: ${receipt.payerMemberName ?? receipt.payerMemberId} • ${receipt.conversionMethod.displayName}',
            ),
            style: const TextStyle(
              fontFamily: AppTypography.sans,
              fontSize: 12,
              color: AppColors.inkSecondary,
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                OutlinedButton(
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (_) =>
                          ElectronicReceiptDialog(inKindReceipt: receipt),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.borderStrong),
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    textStyle: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: Text(appTr('Xem Phiếu')),
                ),
                if (isPending &&
                    ref.watch(
                      canManageContributionEventProvider(receipt.eventId),
                    ))
                  ElevatedButton(
                    onPressed: () => _showProcessLifecycleDialog(receipt),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      textStyle: const TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    child: Text(appTr('Phân loại')),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getInitials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return 'FF';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  void _showProcessLifecycleDialog(InKindElectronicReceiptDto item) {
    if (!ref.read(canManageContributionEventProvider(item.eventId))) return;
    var isSaving = false;
    InKindProcessingStatus selectedStatus =
        InKindProcessingStatus.AddedToCommonAssets;
    final locationController = TextEditingController(
      text: appTr('Gian thờ chính - Nhà thờ tổ đại gia tộc'),
    );

    showTextEditingDialog<void>(
      context: context,
      controllers: [locationController],
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              side: const BorderSide(color: AppColors.gold, width: 1.5),
            ),
            title: Row(
              children: [
                const Icon(Icons.sync_alt, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    appTr('Phân Loại Vòng Đời: ${item.itemName}'),
                    style: const TextStyle(
                      fontFamily: AppTypography.serif,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    appTr(
                      'Chọn phương án xử lý hiện vật sau khi kết thúc nghi lễ tế tổ:',
                    ),
                    style: TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 13,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),

                  RadioListTile<InKindProcessingStatus>(
                    title: Text(appTr('Đã dùng cho sự kiện (Consumed)')),
                    subtitle: Text(
                      appTr('Heo quay, xôi hoa quả chia cho mâm cỗ thụ lộc'),
                    ),
                    value: InKindProcessingStatus.Consumed,
                    groupValue: selectedStatus,
                    activeColor: AppColors.primary,
                    onChanged: (v) => setDialogState(() => selectedStatus = v!),
                  ),
                  RadioListTile<InKindProcessingStatus>(
                    title: Text(appTr('Đã hoàn trả gia chủ (Returned)')),
                    subtitle: Text(
                      appTr('Đồ lễ mượn, bàn ghế dâng lễ hoàn trả sau tiệc'),
                    ),
                    value: InKindProcessingStatus.Returned,
                    groupValue: selectedStatus,
                    activeColor: AppColors.primary,
                    onChanged: (v) => setDialogState(() => selectedStatus = v!),
                  ),
                  RadioListTile<InKindProcessingStatus>(
                    title: Text(
                      appTr(
                        'Nhập tài sản chung Từ Đường (AddedToCommonAssets)',
                      ),
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      appTr(
                        'Đồ thờ tự, lư hương, lục bình... lưu vào kho tài sản dòng họ vĩnh viễn',
                      ),
                    ),
                    value: InKindProcessingStatus.AddedToCommonAssets,
                    groupValue: selectedStatus,
                    activeColor: AppColors.primary,
                    onChanged: (v) => setDialogState(() => selectedStatus = v!),
                  ),

                  if (selectedStatus ==
                      InKindProcessingStatus.AddedToCommonAssets) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: locationController,
                      decoration: InputDecoration(
                        labelText: appTr(
                          'Vị trí lưu kho / đặt tại Nhà Thờ Tổ *',
                        ),
                        prefixIcon: Icon(Icons.place, color: AppColors.primary),
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              OutlinedButton(
                onPressed: () => Navigator.of(ctx).pop(),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                child: Text(appTr('Hủy')),
              ),
              ElevatedButton.icon(
                onPressed: isSaving
                    ? null
                    : () async {
                        if (selectedStatus ==
                                InKindProcessingStatus.AddedToCommonAssets &&
                            locationController.text.trim().isEmpty) {
                          showErrorMessageBox(
                            context: ctx,
                            error: appTr(
                              'Vui lòng nhập vị trí lưu trữ hiện vật.',
                            ),
                          );
                          return;
                        }
                        setDialogState(() => isSaving = true);
                        try {
                          await ref
                              .read(contributionUiProvider.notifier)
                              .processInKindLifecycle(
                                contributionId: item.contributionId,
                                targetStatus: selectedStatus,
                                storageLocation:
                                    selectedStatus ==
                                        InKindProcessingStatus
                                            .AddedToCommonAssets
                                    ? locationController.text.trim()
                                    : null,
                              );
                          if (!mounted || !ctx.mounted) return;
                          Navigator.of(ctx).pop();
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            SnackBar(
                              content: Text(
                                appTr('Đã lưu trạng thái hiện vật.'),
                              ),
                            ),
                          );
                        } catch (error) {
                          if (!ctx.mounted) return;
                          setDialogState(() => isSaving = false);
                          await showErrorMessageBox(
                            context: ctx,
                            title: appTr('Không thể cập nhật hiện vật'),
                            error: error,
                          );
                        }
                      },
                icon: const Icon(Icons.check, size: 16),
                label: Text(appTr('Lưu Trạng Thái')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // Modal lập phiếu tiếp nhận đóng góp mới
  void _showAddContributionModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _AddContributionSheet(initialEventId: _selectedEventId),
    );
  }
}

/// Sheet nhập liệu tiếp nhận Tiền mặt, Chuyển khoản hoặc Hiện vật
/// Trang bị Trợ lý đọc số tiền bằng chữ thời gian thực (Live Preview - UI/UX Pro Max)
class _AddContributionSheet extends ConsumerStatefulWidget {
  final String? initialEventId;
  const _AddContributionSheet({this.initialEventId});

  @override
  ConsumerState<_AddContributionSheet> createState() =>
      _AddContributionSheetState();
}

class _AddContributionSheetState extends ConsumerState<_AddContributionSheet>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isSubmitting = false;

  Future<void> _saveReceipt(
    Future<ElectronicReceiptDialog> Function() save,
  ) async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    try {
      final receipt = await save();
      if (!mounted) return;
      final navigator = Navigator.of(context);
      navigator.pop();
      await showDialog(context: navigator.context, builder: (_) => receipt);
    } catch (error) {
      if (mounted) {
        await showErrorMessageBox(
          context: context,
          title: appTr('Không thể ghi nhận đóng góp'),
          error: error,
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  // Form tiền
  String? _selectedCashMemberId;
  String? _selectedCashEventId;
  bool _isCashCustomMember = false;
  final _cashCustomPayerController = TextEditingController();
  final _cashAmountController = TextEditingController();

  String _liveCashWords = '';

  // Form hiện vật
  String? _selectedInKindMemberId;
  String? _selectedInKindEventId;
  bool _isInKindCustomMember = false;
  final _inKindCustomPayerController = TextEditingController();
  final _itemNameController = TextEditingController();
  final _quantityController = TextEditingController(text: '1');
  final _unitController = TextEditingController();
  final _convertedValueController = TextEditingController();
  ConversionMethod _conversionMethod = ConversionMethod.BtcBenchmark;
  String? _benchmarkId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _selectedCashEventId = widget.initialEventId;
    _selectedInKindEventId = widget.initialEventId;
  }

  @override
  void dispose() {
    _tabController.dispose();
    _cashCustomPayerController.dispose();
    _cashAmountController.dispose();
    _inKindCustomPayerController.dispose();
    _itemNameController.dispose();
    _quantityController.dispose();
    _unitController.dispose();
    _convertedValueController.dispose();
    super.dispose();
  }

  String _convertToWords(double amount) {
    return VietnameseMoneyConverter.toWords(amount);
  }

  @override
  Widget build(BuildContext context) {
    final membersAsync = ref.watch(genealogyMemberListProvider);
    final memberList = membersAsync.value ?? const <BranchMemberItem>[];
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          boxShadow: [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 20,
              offset: Offset(0, -4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Thanh gạt modal
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 10, bottom: 6),
                width: 44,
                height: 4.5,
                decoration: BoxDecoration(
                  color: const Color(0xFFE6DFD8),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),

            // Header Modal
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: const Icon(
                      Icons.post_add,
                      color: AppColors.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          appTr('Tiếp Nhận Đóng Góp Mới'),
                          style: TextStyle(
                            fontFamily: AppTypography.serif,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                        Text(
                          appTr('Cấp phiếu thu điện tử & ghi sổ cái tức thì'),
                          style: TextStyle(
                            fontFamily: AppTypography.sans,
                            fontSize: 12,
                            color: AppColors.inkSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.close,
                      color: AppColors.inkSecondary,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.border),

            // Tabs chọn Tiền mặt / Hiện vật
            Container(
              color: AppColors.surfaceSubtle,
              child: TabBar(
                controller: _tabController,
                labelColor: AppColors.primary,
                indicatorColor: AppColors.primary,
                indicatorWeight: 3,
                labelStyle: const TextStyle(
                  fontFamily: AppTypography.sans,
                  fontWeight: FontWeight.w700,
                ),
                tabs: [
                  Tab(
                    icon: Icon(Icons.payments, size: 18),
                    text: appTr('Tiền Mặt'),
                  ),
                  Tab(
                    icon: Icon(Icons.inventory_2, size: 18),
                    text: appTr('Hiện Vật Dâng Lễ'),
                  ),
                ],
              ),
            ),

            // Nội dung 2 Form
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildCashForm(memberList),
                  _buildInKindForm(memberList),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCashForm(List<BranchMemberItem> memberList) {
    final eventState = ref.watch(eventListProvider);
    final events = eventState.events
        .where(
          (event) =>
              ref.watch(canManageContributionEventProvider(event.eventId)),
        )
        .toList();
    if (events.isEmpty) {
      return Center(
        child: Text(
          appTr('Bạn chưa có quyền ghi nhận đóng góp cho sự kiện nào.'),
        ),
      );
    }
    final effectiveEventId =
        events.any((event) => event.eventId == _selectedCashEventId)
        ? _selectedCashEventId
        : events.first.eventId;

    final effectiveSelectedId =
        _selectedCashMemberId ??
        (memberList.isNotEmpty ? memberList.first.memberId : null);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<String>(
            isExpanded: true,
            menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
            borderRadius: AppTheme.dropdownBorderRadius,
            dropdownColor: AppColors.surface,
            style: AppTheme.dropdownTextStyle,
            icon: AppTheme.dropdownIcon,
            value: events.any((e) => e.eventId == effectiveEventId)
                ? effectiveEventId
                : (events.isNotEmpty ? events.first.eventId : null),
            decoration: InputDecoration(
              labelText: appTr('Kỳ Lễ Giỗ / Sự kiện tiếp nhận *'),
              prefixIcon: Icon(Icons.event_available, color: AppColors.primary),
              border: OutlineInputBorder(),
            ),
            items: events
                .map(
                  (ev) => DropdownMenuItem<String>(
                    value: ev.eventId,
                    child: Text(
                      '${ev.eventName} (${EventLifecycleStatus.fromCode(ev.status).displayName})',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: (val) {
              setState(() {
                _selectedCashEventId = val;
              });
            },
          ),
          const SizedBox(height: 14),

          DropdownButtonFormField<String>(
            isExpanded: true,
            menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
            borderRadius: AppTheme.dropdownBorderRadius,
            dropdownColor: AppColors.surface,
            style: AppTheme.dropdownTextStyle,
            icon: AppTheme.dropdownIcon,
            value: effectiveSelectedId,
            decoration: InputDecoration(
              labelText: appTr('Họ và tên con cháu đóng góp (Cây phả hệ) *'),
              prefixIcon: Icon(Icons.person, color: AppColors.primary),
              border: OutlineInputBorder(),
            ),
            items: [
              ...memberList.map(
                (m) => DropdownMenuItem<String>(
                  value: m.memberId,
                  child: Text(
                    '${m.fullName} (${m.roleInBranch})',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
            onChanged: (val) {
              setState(() {
                _selectedCashMemberId = val;
                _isCashCustomMember = val == '__OTHER__';
              });
            },
          ),
          if (_isCashCustomMember) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _cashCustomPayerController,
              decoration: InputDecoration(
                labelText: appTr('Họ và tên người đóng góp ngoài gia phả *'),
                hintText: appTr('Nhập họ và tên...'),
                prefixIcon: Icon(
                  Icons.person_add_alt_1,
                  color: AppColors.primary,
                ),
                border: OutlineInputBorder(),
              ),
            ),
          ],
          const SizedBox(height: 16),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.payments_outlined,
                  color: AppColors.primary,
                  size: 20,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    appTr('Hình thức: Tiếp Nhận Tiền Mặt Tại Bàn'),
                    style: TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          TextField(
            controller: _cashAmountController,
            inputFormatters: const [VndAmountFormatter()],
            keyboardType: TextInputType.number,
            onChanged: (val) {
              final parsed = parseVndAmount(val) ?? 0;
              setState(() {
                _liveCashWords = parsed > 0 ? _convertToWords(parsed) : '';
              });
            },
            decoration: InputDecoration(
              labelText: appTr('Số tiền đóng góp (VNĐ) *'),
              hintText: 'VD: 2000000',
              floatingLabelBehavior: FloatingLabelBehavior.always,
              prefixIcon: Icon(Icons.monetization_on, color: AppColors.emerald),
              suffixIcon: VndAmountSuffix(),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.emeraldSoft,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              border: Border.all(
                color: AppColors.emerald.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.record_voice_over,
                  size: 18,
                  color: AppColors.emerald,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _liveCashWords.isNotEmpty
                        ? appTr('Số tiền bằng chữ: $_liveCashWords')
                        : appTr('Nhập số tiền để xem bằng chữ'),
                    style: TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: _liveCashWords.isNotEmpty
                          ? AppColors.emerald
                          : AppColors.inkMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          ElevatedButton.icon(
            onPressed: _isSubmitting
                ? null
                : () async {
                    final amount =
                        parseVndAmount(_cashAmountController.text) ?? 0;
                    if (amount <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            appTr('Vui lòng nhập số tiền hợp lệ lớn hơn 0!'),
                          ),
                          backgroundColor: AppColors.danger,
                        ),
                      );
                      return;
                    }

                    final String finalPayerId;
                    final String finalPayerName;
                    if (_isCashCustomMember) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            appTr(
                              'Hệ thống chỉ ghi nhận đóng góp cho thành viên có hồ sơ.',
                            ),
                          ),
                        ),
                      );
                      return;
                    } else {
                      final targetId =
                          _selectedCashMemberId ??
                          memberList.firstOrNull?.memberId;
                      final found = memberList
                          .where((member) => member.memberId == targetId)
                          .firstOrNull;
                      if (found == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              appTr('Vui lòng chọn thành viên đóng góp.'),
                            ),
                          ),
                        );
                        return;
                      }
                      finalPayerId = found.memberId;
                      finalPayerName = found.fullName;
                    }

                    final chosenEventId = effectiveEventId;
                    if (chosenEventId == null) return;

                    await _saveReceipt(() async {
                      final newReceipt = await ref
                          .read(contributionUiProvider.notifier)
                          .recordCashContribution(
                            eventId: chosenEventId,
                            payerMemberId: finalPayerId,
                            payerMemberName: finalPayerName,
                            amount: amount,
                            paymentMethod: PaymentMethod.Cash,
                          );

                      return ElectronicReceiptDialog(cashReceipt: newReceipt);
                    });
                  },
            icon: const Icon(Icons.check_circle, size: 20),
            label: Text(
              appTr('Xác Nhận & Cấp Phiếu Thu Điện Tử'),
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInKindForm(List<BranchMemberItem> memberList) {
    final eventState = ref.watch(eventListProvider);
    final events = eventState.events
        .where(
          (event) =>
              ref.watch(canManageContributionEventProvider(event.eventId)),
        )
        .toList();
    if (events.isEmpty) {
      return Center(
        child: Text(
          appTr('Bạn chưa có quyền ghi nhận đóng góp cho sự kiện nào.'),
        ),
      );
    }
    final effectiveEventId =
        events.any((event) => event.eventId == _selectedInKindEventId)
        ? _selectedInKindEventId!
        : events.first.eventId;

    final useBenchmark = _conversionMethod == ConversionMethod.BtcBenchmark;
    final prices = useBenchmark
        ? ref.watch(eventBenchmarksProvider(effectiveEventId))
        : null;
    final options = (prices?.value ?? const <EventItemBenchmarkDto>[])
        .where((p) => p.eventId == effectiveEventId && p.benchmarkId.isNotEmpty)
        .toList();
    final selected = options.firstWhereOrNull(
      (p) => p.benchmarkId == _benchmarkId,
    );
    final quantity = parseItemQuantity(_quantityController.text);
    final total = useBenchmark
        ? selected?.totalFor(quantity)
        : parseVndAmount(_convertedValueController.text);
    final words = total != null && total > 0 ? _convertToWords(total) : '';
    final effectiveSelectedId =
        _selectedInKindMemberId ??
        (memberList.isNotEmpty ? memberList.first.memberId : null);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<String>(
            isExpanded: true,
            menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
            borderRadius: AppTheme.dropdownBorderRadius,
            dropdownColor: AppColors.surface,
            style: AppTheme.dropdownTextStyle,
            icon: AppTheme.dropdownIcon,
            value: events.any((e) => e.eventId == effectiveEventId)
                ? effectiveEventId
                : (events.isNotEmpty ? events.first.eventId : null),
            decoration: InputDecoration(
              labelText: appTr('Kỳ Lễ Giỗ / Sự kiện dâng lễ *'),
              prefixIcon: Icon(Icons.event_available, color: AppColors.primary),
              border: OutlineInputBorder(),
            ),
            items: events
                .map(
                  (ev) => DropdownMenuItem<String>(
                    value: ev.eventId,
                    child: Text(
                      '${ev.eventName} (${EventLifecycleStatus.fromCode(ev.status).displayName})',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: (val) {
              setState(() {
                _selectedInKindEventId = val;
                _benchmarkId = null;
              });
            },
          ),
          const SizedBox(height: 14),

          DropdownButtonFormField<String>(
            isExpanded: true,
            menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
            borderRadius: AppTheme.dropdownBorderRadius,
            dropdownColor: AppColors.surface,
            style: AppTheme.dropdownTextStyle,
            icon: AppTheme.dropdownIcon,
            value: effectiveSelectedId,
            decoration: InputDecoration(
              labelText: appTr('Họ và tên con cháu đóng góp (Cây phả hệ) *'),
              prefixIcon: Icon(Icons.person, color: AppColors.primary),
              border: OutlineInputBorder(),
            ),
            items: [
              ...memberList.map(
                (m) => DropdownMenuItem<String>(
                  value: m.memberId,
                  child: Text(
                    '${m.fullName} (${m.roleInBranch})',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
            onChanged: (val) {
              setState(() {
                _selectedInKindMemberId = val;
                _isInKindCustomMember = val == '__OTHER__';
              });
            },
          ),
          if (_isInKindCustomMember) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _inKindCustomPayerController,
              decoration: InputDecoration(
                labelText: appTr('Họ và tên người đóng góp ngoài gia phả *'),
                hintText: appTr('Nhập họ và tên...'),
                prefixIcon: Icon(
                  Icons.person_add_alt_1,
                  color: AppColors.primary,
                ),
                border: OutlineInputBorder(),
              ),
            ),
          ],
          const SizedBox(height: 14),

          if (useBenchmark)
            if (prices!.isLoading)
              const LinearProgressIndicator()
            else if (prices.hasError || options.isEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    prices.hasError
                        ? appTr('Không tải được định mức của sự kiện.')
                        : appTr(
                            'Sự kiện chưa có định mức. Hãy thêm định mức trong Thông tin dòng họ hoặc chọn phương thức quy đổi khác.',
                          ),
                  ),
                  TextButton.icon(
                    onPressed: () => ref.invalidate(
                      eventBenchmarksProvider(effectiveEventId),
                    ),
                    icon: const Icon(Icons.refresh),
                    label: Text(appTr('Tải lại')),
                  ),
                ],
              )
            else
              DropdownButtonFormField<String>(
                key: ValueKey('benchmark_$effectiveEventId'),
                initialValue: selected?.benchmarkId,
                isExpanded: true,
                style: AppTheme.dropdownTextStyle,
                menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
                decoration: InputDecoration(
                  labelText: appTr('Định mức hiện vật *'),
                  border: const OutlineInputBorder(),
                ),
                items: [
                  for (final p in options)
                    DropdownMenuItem(
                      value: p.benchmarkId,
                      child: Text(
                        '${p.itemName} • ${formatVndInput(p.unitPrice)} đ/${p.unit}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (id) => setState(() => _benchmarkId = id),
              )
          else
            TextField(
              controller: _itemNameController,
              decoration: InputDecoration(
                labelText: appTr('Tên vật phẩm / đồ lễ dâng hương *'),
                hintText: appTr('VD: Bộ đỉnh đồng tam sự chạm khắc'),
                prefixIcon: Icon(Icons.inventory_2, color: AppColors.amber),
                border: OutlineInputBorder(),
              ),
            ),
          const SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _quantityController,
                  onChanged: (_) => setState(() {}),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: appTr('Số lượng *'),
                    errorText: quantity == null
                        ? appTr('Từ 0,01, tối đa 2 số lẻ')
                        : null,
                    hintText: '1',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: useBenchmark
                    ? InputDecorator(
                        decoration: InputDecoration(
                          labelText: appTr('Đơn vị tính *'),
                          border: const OutlineInputBorder(),
                        ),
                        child: Text(selected?.unit ?? '—'),
                      )
                    : TextField(
                        controller: _unitController,
                        decoration: InputDecoration(
                          labelText: appTr('Đơn vị tính *'),
                          hintText: appTr('VD: bộ, món, chiếc'),
                          border: OutlineInputBorder(),
                        ),
                      ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          DropdownButtonFormField<ConversionMethod>(
            menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
            borderRadius: AppTheme.dropdownBorderRadius,
            dropdownColor: AppColors.surface,
            style: AppTheme.dropdownTextStyle,
            icon: AppTheme.dropdownIcon,
            isExpanded: true,
            value: _conversionMethod,
            decoration: InputDecoration(
              labelText: appTr('Phương thức quy đổi giá trị *'),
              border: OutlineInputBorder(),
            ),
            items: [
              DropdownMenuItem(
                value: ConversionMethod.BtcBenchmark,
                child: Text(appTr('Định Mức Ban Tổ Chức')),
              ),
              DropdownMenuItem(
                value: ConversionMethod.Invoice,
                child: Text(appTr('Hóa Đơn Mua Hàng Thực Tế')),
              ),
              DropdownMenuItem(
                value: ConversionMethod.Agreement,
                child: Text(appTr('Hội Đồng Gia Tộc Thỏa Thuận')),
              ),
            ],
            onChanged: (val) {
              if (val != null) setState(() => _conversionMethod = val);
            },
          ),
          const SizedBox(height: 14),

          if (useBenchmark)
            InputDecorator(
              decoration: InputDecoration(
                labelText: appTr('Giá trị theo định mức (VNĐ)'),
                errorText: selected != null && quantity != null && total == null
                    ? appTr('Cần quy đổi thành số đồng nguyên hợp lệ.')
                    : null,
                border: const OutlineInputBorder(),
              ),
              child: Text(total == null ? '—' : '${formatVndInput(total)} đ'),
            )
          else
            TextField(
              controller: _convertedValueController,
              inputFormatters: const [VndAmountFormatter()],
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: appTr('Giá trị quy đổi ước tính (VNĐ) *'),
                hintText: 'VD: 5000000',
                prefixIcon: Icon(Icons.price_check, color: AppColors.amber),
                suffixIcon: VndAmountSuffix(),
                border: OutlineInputBorder(),
              ),
            ),
          const SizedBox(height: 8),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.amberSoft,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              border: Border.all(
                color: AppColors.amber.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.record_voice_over,
                  size: 18,
                  color: AppColors.amber,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    words.isNotEmpty
                        ? appTr('Giá trị bằng chữ: $words')
                        : appTr('Nhập giá trị quy đổi để xem bằng chữ'),
                    style: TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: words.isNotEmpty
                          ? AppColors.amber
                          : AppColors.inkMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          ElevatedButton.icon(
            onPressed:
                _isSubmitting ||
                    (useBenchmark && (selected == null || total == null))
                ? null
                : () async {
                    final item =
                        selected?.itemName ?? _itemNameController.text.trim();
                    final unit = selected?.unit ?? _unitController.text.trim();
                    if (quantity == null ||
                        item.isEmpty ||
                        unit.isEmpty ||
                        total == null) {
                      showErrorMessageBox(
                        context: context,
                        error: appTr(
                          'Vui lòng nhập tên, đơn vị, số lượng và giá trị hiện vật hợp lệ.',
                        ),
                      );
                      return;
                    }

                    final String finalPayerId;
                    final String finalPayerName;
                    if (_isInKindCustomMember) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            appTr(
                              'Hệ thống chỉ ghi nhận đóng góp cho thành viên có hồ sơ.',
                            ),
                          ),
                        ),
                      );
                      return;
                    } else {
                      final targetId =
                          _selectedInKindMemberId ??
                          memberList.firstOrNull?.memberId;
                      final found = memberList
                          .where((member) => member.memberId == targetId)
                          .firstOrNull;
                      if (found == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              appTr('Vui lòng chọn thành viên đóng góp.'),
                            ),
                          ),
                        );
                        return;
                      }
                      finalPayerId = found.memberId;
                      finalPayerName = found.fullName;
                    }

                    final chosenEventId = effectiveEventId;

                    await _saveReceipt(() async {
                      final newReceipt = await ref
                          .read(contributionUiProvider.notifier)
                          .recordInKindContribution(
                            eventId: chosenEventId,
                            payerMemberId: finalPayerId,
                            payerMemberName: finalPayerName,
                            itemName: item,
                            quantity: quantity,
                            unit: unit,
                            benchmarkId: selected?.benchmarkId,
                            conversionMethod: _conversionMethod,
                            convertedMonetaryValue: total,
                          );

                      return ElectronicReceiptDialog(inKindReceipt: newReceipt);
                    });
                  },
            icon: const Icon(Icons.check_circle, size: 20),
            label: Text(
              appTr('Tiếp Nhận Hiện Vật & Xuất Phiếu'),
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
