import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/error_message_box.dart';
import '../../../../core/widgets/heritage_card.dart';
import '../../../../core/widgets/heritage_shell_scope.dart';
import '../../../shared/presentation/widgets/heritage_nav_bar.dart';
import '../../data/models/contribution_models.dart';
import '../../data/repositories/contribution_repository_impl.dart';
import '../providers/active_vietqr_payment_provider.dart';
import '../providers/contribution_ui_provider.dart';
import '../providers/branch_recursive_contribution_providers.dart';

import '../../../../core/l10n/app_translator.dart';

/// Màn hình 'Đóng góp của tôi' (US-49, Task #175)
/// Hiển thị lịch sử đóng góp cá nhân, tổng đóng góp của nhánh gia đình và nút Xem / In / Tải phiếu thu PDF.
/// Nối trực tiếp 100% Backend REST API (GET /api/v1/contributions/my-history, GET /api/v1/contributions/receipts/{receiptNumber}/pdf).
class MyContributionHistoryScreen extends ConsumerStatefulWidget {
  const MyContributionHistoryScreen({super.key});

  @override
  ConsumerState<MyContributionHistoryScreen> createState() =>
      _MyContributionHistoryScreenState();
}

class _MyContributionHistoryScreenState
    extends ConsumerState<MyContributionHistoryScreen> {
  bool _includeFamily = false;
  final _currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
  final _dateFormat = DateFormat('dd/MM/yyyy HH:mm');

  // Trạng thái đang tải file PDF
  String? _downloadingReceiptNumber;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        ref.invalidate(myContributionHistoryProvider);
      }
    });
  }

  Future<void> _handleDownloadPdf(String receiptNumber) async {
    setState(() => _downloadingReceiptNumber = receiptNumber);
    try {
      final repo = ref.read(contributionRepositoryProvider);
      final pdfBytes = await repo.downloadReceiptPdf(receiptNumber);

      await Printing.layoutPdf(
        onLayout: (_) => pdfBytes,
        name: 'Phieu_Thu_$receiptNumber.pdf',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(formatErrorMessage(e)),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _downloadingReceiptNumber = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final activePayment = ref.watch(activeVietQrPaymentProvider);
    final historyAsync = ref.watch(
      myContributionHistoryProvider(_includeFamily),
    );
    final isDesktop = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      backgroundColor: HeritageShellScope.scaffoldBackgroundColor(context),
      appBar: HeritageShellScope.appBarOrNull(
        context,
        const HeritageNavBar(currentRoute: '/contributions/my-history'),
      ),
      bottomNavigationBar: const HeritageBottomNavBar(
        currentRoute: '/contributions/my-history',
      ),
      body: historyAsync.when(
        loading: () => Center(
          child: Padding(
            padding: EdgeInsets.all(40),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: AppColors.primary),
                SizedBox(height: 16),
                Text(
                  appTr('Đang tải lịch sử công đức & đóng góp từ hệ thống...'),
                  style: TextStyle(
                    fontFamily: AppTypography.sans,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
        error: (err, stack) => Center(
          child: Padding(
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
                  formatErrorMessage(err),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    color: AppColors.danger,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => ref.refresh(
                    myContributionHistoryProvider(_includeFamily),
                  ),
                  icon: const Icon(Icons.refresh, size: 16),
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
        data: (history) {
          final titleRow = Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: AppColors.gold),
                ),
                child: const Icon(
                  Icons.history_edu,
                  color: AppColors.primary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appTr('Đóng Góp Của Tôi & Gia Đình'),
                      style: TextStyle(
                        fontFamily: AppTypography.serif,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      appTr(
                        'Thành viên: ${history.memberName} • Chi phái: ${history.branchName ?? 'Đại Tôn'}',
                      ),
                      style: const TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 12.5,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );

          final switchPill = Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.full),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  appTr('Bao gồm gia đình/nhánh:'),
                  style: TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(width: 8),
                Switch(
                  value: _includeFamily,
                  activeThumbColor: AppColors.primary,
                  onChanged: (val) {
                    setState(() => _includeFamily = val);
                  },
                ),
              ],
            ),
          );

          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              isDesktop ? 24 : 16,
              20,
              isDesktop ? 24 : 16,
              36,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Tiêu đề phân hệ (responsive chống tràn ngang trên Mobile)
                    LayoutBuilder(
                      builder: (context, constraints) {
                        if (constraints.maxWidth >= 720) {
                          return Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(child: titleRow),
                              const SizedBox(width: 16),
                              switchPill,
                            ],
                          );
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            titleRow,
                            const SizedBox(height: 12),
                            switchPill,
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 20),

                    if (activePayment.activeQr != null) ...[
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.amberSoft.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(
                            color: AppColors.amber.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.amber,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    appTr(
                                      'Có 1 giao dịch VietQR đang chờ xác nhận (${_currencyFormat.format(activePayment.activeQr!.amount)})',
                                    ),
                                    style: const TextStyle(
                                      fontFamily: AppTypography.sans,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              appTr(
                                'Mã nội dung: ${activePayment.activeQr!.transferContent} • Tự động cập nhật ngay khi ngân hàng hoặc Thủ quỹ xác nhận.',
                              ),
                              style: const TextStyle(
                                fontFamily: AppTypography.sans,
                                fontSize: 12.5,
                                color: AppColors.inkSecondary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: activePayment.isCheckingNow
                                      ? null
                                      : () => ref
                                            .read(
                                              activeVietQrPaymentProvider
                                                  .notifier,
                                            )
                                            .checkNow(),
                                  icon: const Icon(
                                    Icons.sync_rounded,
                                    size: 16,
                                  ),
                                  label: Text(
                                    activePayment.isCheckingNow
                                        ? appTr('Đang kiểm tra...')
                                        : appTr('Kiểm tra ngay'),
                                  ),
                                ),
                                FilledButton.icon(
                                  onPressed: () =>
                                      context.go('/contributions/online'),
                                  icon: const Icon(Icons.qr_code_2, size: 16),
                                  label: Text(appTr('Xem lại mã QR')),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Hai thẻ tổng quan đóng góp (US-49)
                    if (isDesktop)
                      Row(
                        children: [
                          Expanded(
                            child: _buildSummaryCard(
                              title: appTr('TỔNG ĐÓNG GÓP CÁ NHÂN'),
                              amount: history.totalPersonalContributed,
                              subtitle: appTr(
                                'Các khoản ghi nhận đứng tên trực tiếp bạn',
                              ),
                              icon: Icons.person_pin,
                              accentColor: AppColors.emerald,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildSummaryCard(
                              title: appTr('TỔNG ĐÓNG GÓP CẢ NHÁNH / GIA ĐÌNH'),
                              amount: history.totalAllocated,
                              subtitle: appTr(
                                'Bao gồm phần phân bổ công đức cho hộ gia đình',
                              ),
                              icon: Icons.family_restroom,
                              accentColor: AppColors.gold,
                            ),
                          ),
                        ],
                      )
                    else
                      Column(
                        children: [
                          _buildSummaryCard(
                            title: appTr('TỔNG ĐÓNG GÓP CÁ NHÂN'),
                            amount: history.totalPersonalContributed,
                            subtitle: appTr(
                              'Các khoản ghi nhận đứng tên trực tiếp bạn',
                            ),
                            icon: Icons.person_pin,
                            accentColor: AppColors.emerald,
                          ),
                          const SizedBox(height: 12),
                          _buildSummaryCard(
                            title: appTr('TỔNG ĐÓNG GÓP CẢ NHÁNH / GIA ĐÌNH'),
                            amount: history.totalAllocated,
                            subtitle: appTr(
                              'Bao gồm phần phân bổ công đức cho hộ gia đình',
                            ),
                            icon: Icons.family_restroom,
                            accentColor: AppColors.gold,
                          ),
                        ],
                      ),

                    // Chi tiết phân rã đệ quy chi nhánh (US-11 & US-49: BranchContributionController)
                    if (history.branchId != null &&
                        ref.watch(
                          canReadBranchSummaryProvider(history.branchId!),
                        )) ...[
                      const SizedBox(height: 14),
                      ref
                          .watch(
                            branchRecursiveContributionProvider(
                              BranchContributionQueryParam(
                                branchId: history.branchId!,
                              ),
                            ),
                          )
                          .when(
                            data: (branchSummary) => HeritageCard(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              backgroundColor: AppColors.goldSoft,
                              borderColor: AppColors.gold.withValues(
                                alpha: 0.7,
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.account_tree_outlined,
                                    color: AppColors.primary,
                                    size: 22,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text.rich(
                                      TextSpan(
                                        children: [
                                          TextSpan(
                                            text: appTr(
                                              'Tổng đóng góp đệ quy toàn chi phái ${branchSummary.branchName}: ',
                                            ),
                                            style: const TextStyle(
                                              fontFamily: AppTypography.sans,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.ink,
                                              fontSize: 13,
                                            ),
                                          ),
                                          TextSpan(
                                            text: _currencyFormat.format(
                                              branchSummary
                                                  .totalRecursiveAmount,
                                            ),
                                            style: AppTypography.mono(
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.primary,
                                              fontSize: 13.5,
                                            ),
                                          ),
                                          TextSpan(
                                            text: appTr(
                                              ' (Trực tiếp chi phái: ${_currencyFormat.format(branchSummary.directTotalAmount)} • Các nhánh con: ${_currencyFormat.format(branchSummary.descendantsTotalAmount)})',
                                            ),
                                            style: const TextStyle(
                                              fontFamily: AppTypography.sans,
                                              color: AppColors.inkSecondary,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            loading: () => const SizedBox.shrink(),
                            error: (_, __) => const SizedBox.shrink(),
                          ),
                    ],
                    const SizedBox(height: 24),

                    // Danh sách chi tiết các lần đóng góp
                    HeritageCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  appTr(
                                    'Sổ Lịch Sử Đóng Góp (${history.items.length} giao dịch)',
                                  ),
                                  style: const TextStyle(
                                    fontFamily: AppTypography.serif,
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.ink,
                                  ),
                                ),
                                Text(
                                  appTr(
                                    'Dữ liệu đối soát trực tiếp từ máy chủ',
                                  ),
                                  style: TextStyle(
                                    fontFamily: AppTypography.sans,
                                    fontSize: 11.5,
                                    color: AppColors.inkMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Divider(height: 1, color: AppColors.border),

                          if (history.items.isEmpty)
                            Padding(
                              padding: EdgeInsets.all(40),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.receipt_long_outlined,
                                    size: 48,
                                    color: AppColors.inkMuted,
                                  ),
                                  SizedBox(height: 12),
                                  Text(
                                    appTr(
                                      'Chưa có lịch sử đóng góp nào được ghi nhận.',
                                    ),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: AppTypography.sans,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    appTr(
                                      'Các khoản công đức trực tiếp hoặc qua VietQR sẽ tự động xuất hiện tại đây.',
                                    ),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: AppTypography.sans,
                                      color: AppColors.inkMuted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: history.items.length,
                              separatorBuilder: (_, __) => const Divider(
                                height: 1,
                                color: AppColors.border,
                              ),
                              itemBuilder: (ctx, idx) {
                                final item = history.items[idx];
                                return _buildHistoryItemRow(item, isDesktop);
                              },
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSummaryCard({
    required String title,
    required double amount,
    required String subtitle,
    required IconData icon,
    required Color accentColor,
  }) {
    return HeritageCard(
      padding: const EdgeInsets.all(18),
      topAccentColor: accentColor,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(icon, color: accentColor, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: AppColors.inkSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _currencyFormat.format(amount),
                  style: AppTypography.mono(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: accentColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 11.5,
                    color: AppColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryItemRow(
    MemberContributionHistoryItemDto item,
    bool isDesktop,
  ) {
    final isCash = item.contributionType == 'Cash';
    final amountColor = isCash ? AppColors.emerald : AppColors.amber;
    final dateStr = item.contributionDate != null
        ? _dateFormat.format(item.contributionDate!)
        : appTr('Chưa cập nhật');
    final isDownloading = _downloadingReceiptNumber == item.receiptNumber;

    final typeIcon = Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isCash ? AppColors.emeraldSoft : AppColors.amberSoft,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Icon(
        isCash ? Icons.payments : Icons.inventory_2,
        color: amountColor,
        size: 20,
      ),
    );

    final infoContent = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              item.receiptNumber,
              style: AppTypography.mono(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.surfaceSubtle,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                item.paymentMethod.displayName,
                style: const TextStyle(
                  fontFamily: AppTypography.sans,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: AppColors.inkSecondary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          isCash
              ? appTr('Đóng góp tiền mặt / chuyển khoản')
              : appTr('Hiện vật: ${item.itemName ?? 'Cúng tiến'}'),
          style: const TextStyle(
            fontFamily: AppTypography.sans,
            fontWeight: FontWeight.bold,
            fontSize: 13.5,
            color: AppColors.ink,
          ),
        ),
        Text(
          appTr('Sự kiện: ${item.eventName ?? item.eventId} • $dateStr'),
          style: const TextStyle(
            fontFamily: AppTypography.sans,
            fontSize: 11.5,
            color: AppColors.inkMuted,
          ),
        ),
      ],
    );

    final amountContent = Column(
      crossAxisAlignment: isDesktop
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          _currencyFormat.format(item.totalMonetaryValue),
          style: AppTypography.mono(
            fontWeight: FontWeight.w700,
            fontSize: 14.5,
            color: amountColor,
          ),
        ),
        if (item.myAllocatedAmount > 0 &&
            item.myAllocatedAmount != item.totalMonetaryValue)
          Text(
            appTr('Phân bổ: ${_currencyFormat.format(item.myAllocatedAmount)}'),
            style: AppTypography.mono(
              fontSize: 11,
              color: AppColors.emerald,
              fontWeight: FontWeight.w600,
            ),
          ),
      ],
    );

    final pdfButton = ElevatedButton.icon(
      onPressed: isDownloading
          ? null
          : () => _handleDownloadPdf(item.receiptNumber),
      icon: isDownloading
          ? const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : const Icon(Icons.picture_as_pdf, size: 16),
      label: Text(isDownloading ? appTr('Đang tải...') : appTr('In / Tải PDF')),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        textStyle: const TextStyle(
          fontFamily: AppTypography.sans,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );

    if (!isDesktop) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                typeIcon,
                const SizedBox(width: 12),
                Expanded(child: infoContent),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: amountContent),
                const SizedBox(width: 10),
                pdfButton,
              ],
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          typeIcon,
          const SizedBox(width: 14),
          Expanded(flex: 4, child: infoContent),
          Expanded(flex: 3, child: amountContent),
          const SizedBox(width: 16),
          pdfButton,
        ],
      ),
    );
  }
}
