import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/files/member_file_actions.dart';
import '../../../../core/security/rbac_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/vnd_amount_input.dart';
import '../../../../core/widgets/error_message_box.dart';
import '../../../../core/widgets/text_editing_dialog.dart';
import '../../../event/presentation/providers/event_providers.dart';
import '../../../../core/widgets/heritage_shell_scope.dart';
import '../../data/models/advance_voucher_models.dart';
import '../../data/datasources/settlement_remote_datasource.dart';
import '../../data/models/settlement_models.dart';
import '../providers/settlement_providers.dart';
import '../widgets/confirm_settlement_balance_dialog.dart';
import '../widgets/reject_settlement_dialog.dart';
import '../widgets/submit_settlement_dialog.dart';

import '../../../../core/l10n/app_translator.dart';

/// Màn hình Đối Soát & Quyết Toán Chi Tiêu Sự Kiện dành cho Thủ Quỹ & BTC (Task #193, #196, #199).
class SettlementAuditScreen extends ConsumerStatefulWidget {
  final String eventId;
  final String? eventName;

  const SettlementAuditScreen({
    super.key,
    required this.eventId,
    this.eventName,
  });

  @override
  ConsumerState<SettlementAuditScreen> createState() =>
      _SettlementAuditScreenState();
}

class _SettlementAuditScreenState extends ConsumerState<SettlementAuditScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  static const Color primaryColor = AppColors.primary; // Đỏ huyết dụ
  static const Color backgroundColor = AppColors.canvas; // Trắng ngà
  static const Color dangerColor = AppColors.danger; // Đỏ cờ chặn
  static const Color amberColor = AppColors.amber;
  static const Color emeraldColor = AppColors.tealLedger;

  String _loadErrorMessage(Object error) {
    if (error is DioException) {
      return switch (error.type) {
        DioExceptionType.connectionError => appTr(
          'Không thể kết nối đến máy chủ. Vui lòng kiểm tra kết nối mạng.',
        ),
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout => appTr(
          'Máy chủ phản hồi quá lâu. Vui lòng thử lại.',
        ),
        _ => switch (error.response?.statusCode ?? 0) {
          401 => appTr('Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.'),
          403 => appTr(
            'Bạn không có quyền xem hồ sơ quyết toán của sự kiện này.',
          ),
          404 => appTr('Không tìm thấy dữ liệu quyết toán được yêu cầu.'),
          >= 500 => appTr('Máy chủ đang gặp sự cố. Vui lòng thử lại sau.'),
          _ => appTr('Không thể tải hồ sơ quyết toán. Vui lòng thử lại.'),
        },
      };
    }
    if (error is FormatException || error is TypeError) {
      return appTr('Máy chủ trả về dữ liệu quyết toán không hợp lệ.');
    }
    return appTr('Không thể tải hồ sơ quyết toán. Vui lòng thử lại.');
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String? _storedReceiptFileName(String reference) {
    return RegExp(r'^CHUNG_TU_CHI/[^/]+/[^/]+/([^/]+)$')
        .firstMatch(reference)
        ?.group(1);
  }

  Widget _receiptImage(
    String settlementId,
    String reference, {
    required BoxFit fit,
    required Widget error,
  }) {
    final fileName = _storedReceiptFileName(reference);
    if (fileName == null) {
      return Image.network(
        reference,
        fit: fit,
        errorBuilder: (_, _, _) => error,
      );
    }
    return Consumer(
      builder: (context, ref, child) => ref
          .watch(
            settlementReceiptProvider((
              settlementId: settlementId,
              fileName: fileName,
            )),
          )
          .when(
            data: (bytes) =>
                Image.memory(bytes, fit: fit, errorBuilder: (_, _, _) => error),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => error,
          ),
    );
  }

  Future<void> _downloadReceiptPdf(String settlementId, String fileName) async {
    try {
      final bytes = await ref
          .read(settlementRemoteDataSourceProvider)
          .downloadReceipt(settlementId, fileName);
      if (!mounted) return;
      await ref
          .read(memberFileActionsProvider)
          .save(bytes, fileName, 'application/pdf');
    } catch (error) {
      if (!mounted) return;
      showErrorMessageBox(
        context: context,
        error: error,
        title: appTr('Không thể tải tệp hóa đơn'),
      );
    }
  }

  void _showImagePreview(
    BuildContext context,
    String settlementId,
    String imageUrl,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          alignment: Alignment.center,
          children: [
            InteractiveViewer(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: _receiptImage(
                  settlementId,
                  imageUrl,
                  fit: BoxFit.contain,
                  error: Container(
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.broken_image_rounded,
                          size: 48,
                          color: dangerColor,
                        ),
                        SizedBox(height: 12),
                        Text(
                          appTr('Không thể tải hình ảnh hóa đơn'),
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: CircleAvatar(
                backgroundColor: Colors.black.withAlpha(150),
                radius: 18,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white, size: 18),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleReconcileDirect(
    BuildContext context,
    AdvanceSettlementAuditItem item,
  ) async {
    final actual =
        item.settlement?.actualExpenseAmount ??
        item.advance.advanceAmount.toDouble();
    final actualCtrl = TextEditingController(
      text: NumberFormat('#,##0', 'vi_VN').format(actual.round()),
    );
    final notesCtrl = TextEditingController(
      text: item.settlement?.expenseNotes ?? '',
    );
    await showTextEditingDialog<bool>(
      context: context,
      controllers: [actualCtrl, notesCtrl],
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.fact_check_rounded, color: emeraldColor, size: 22),
            SizedBox(width: 8),
            Text(
              appTr('Duyệt Đối Soát Quyết Toán'),
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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
                  'Xác nhận duyệt chứng từ hợp lệ cho phiếu tạm ứng ${item.advance.advanceVoucherId}.',
                ),
                style: const TextStyle(fontSize: 13, color: Color(0xFF6B5E55)),
              ),
              const SizedBox(height: 14),
              Text(
                appTr('Số tiền thực chi được duyệt (VNĐ):'),
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: actualCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: const [VndAmountFormatter()],
                decoration: const InputDecoration(
                  suffixIcon: VndAmountSuffix(),
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                appTr('Ghi chú của Thủ quỹ:'),
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: notesCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  hintText: appTr('Nhập ghi chú đối soát...'),
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.all(10),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(appTr('Hủy')),
          ),
          ElevatedButton(
            onPressed: () async {
              final clean = actualCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
              final amount = double.tryParse(clean);
              if (amount == null) {
                showErrorMessageBox(
                  context: ctx,
                  error: appTr('Vui lòng nhập số tiền thực chi.'),
                );
                return;
              }
              final notes = notesCtrl.text.trim();
              Navigator.pop(ctx, true);

              try {
                final controller = ref.read(settlementActionControllerProvider);
                final approved = await controller.reconcileSettlement(
                  ReconcileSettlementRequestDto(
                    advanceVoucherId: item.advance.advanceVoucherId,
                    actualExpenseAmount: amount,
                    expenseNotes: notes.isEmpty ? null : notes,
                  ),
                );
                if (context.mounted) {
                  final needsBalance =
                      approved.settlementStatus ==
                          ExpenseSettlementStatusEnum.valid &&
                      approved.differenceAmount != 0;
                  _tabController.animateTo(needsBalance ? 3 : 4);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: emeraldColor,
                      content: Text(
                        needsBalance
                            ? appTr(
                                'Đã duyệt quyết toán. Phiếu đang chờ hoàn/bù.',
                              )
                            : appTr('Đã duyệt và tất toán phiếu.'),
                      ),
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  showErrorMessageBox(
                    context: context,
                    error: e,
                    title: appTr('Đối soát thất bại'),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: emeraldColor,
              foregroundColor: Colors.white,
            ),
            child: Text(appTr('Xác nhận Duyệt')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentSession = ref.watch(dualRbacSessionProvider);
    final canOpenLedger = currentSession
        .rolesForEvent(widget.eventId)
        .any(
          (ctx) =>
              ctx.role == EventContextualRole.eventTreasurer ||
              ctx.role == EventContextualRole.headOfOrganizer,
        );
    final canOpenSettlementLock = currentSession.canAccessEventLock(
      eventId: widget.eventId,
    );
    final auditListAsync = ref.watch(eventSettlementsProvider(widget.eventId));
    final isInsideShell = HeritageShellScope.isInside(context);

    final tabBar = TabBar(
      controller: _tabController,
      isScrollable: true,
      tabAlignment: TabAlignment.start,
      labelColor: primaryColor,
      unselectedLabelColor: AppColors.inkSecondary,
      indicatorColor: primaryColor,
      indicatorWeight: 3,
      labelStyle: const TextStyle(
        fontFamily: AppTypography.sans,
        fontSize: 12.5,
        fontWeight: FontWeight.bold,
      ),
      tabs: [
        Tab(text: appTr('Tất cả')),
        _buildTabWithCount(
          appTr('Chờ đối soát'),
          auditListAsync.value?.where((i) => i.isPendingReview).length,
          amberColor,
        ),
        _buildTabWithCount(
          appTr('Cần giải trình'),
          auditListAsync.value?.where((i) => i.isNeedsExplanation).length,
          dangerColor,
        ),
        _buildTabWithCount(
          appTr('Chờ hoàn/bù'),
          auditListAsync.value?.where((i) => i.isAwaitingBalance).length,
          emeraldColor,
        ),
        Tab(text: appTr('Đã hoàn tất')),
      ],
    );

    final auditContent = auditListAsync.when(
      skipLoadingOnRefresh: false,
      loading: () => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(strokeWidth: 2.5, color: primaryColor),
            SizedBox(height: 12),
            Text(
              appTr('Đang tải danh sách hồ sơ quyết toán từ máy chủ...'),
              style: TextStyle(fontSize: 12, color: AppColors.inkSecondary),
            ),
          ],
        ),
      ),
      error: (err, st) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 48,
                color: dangerColor,
              ),
              const SizedBox(height: 12),
              Text(
                appTr('Không thể tải dữ liệu quyết toán từ máy chủ'),
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                _loadErrorMessage(err),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.inkSecondary,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () =>
                    ref.invalidate(eventSettlementsProvider(widget.eventId)),
                icon: const Icon(Icons.refresh, size: 16),
                label: Text(appTr('Thử lại')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
      data: (items) {
        return TabBarView(
          controller: _tabController,
          children: [
            _buildAuditList(items),
            _buildAuditList(items.where((i) => i.isPendingReview).toList()),
            _buildAuditList(items.where((i) => i.isNeedsExplanation).toList()),
            _buildAuditList(items.where((i) => i.isAwaitingBalance).toList()),
            _buildAuditList(items.where((i) => i.isSettled).toList()),
          ],
        );
      },
    );

    return Scaffold(
      backgroundColor: HeritageShellScope.scaffoldBackgroundColor(
        context,
        backgroundColor,
      ),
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
                onPressed: () => context.pop(),
              ),
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    appTr('Đối Soát & Quyết Toán Chi Tiêu'),
                    style: TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.ink,
                    ),
                  ),
                  Text(
                    widget.eventName != null
                        ? widget.eventName!
                        : appTr('Sự kiện ID: ${widget.eventId}'),
                    style: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 11,
                      color: AppColors.inkSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
              actions: [
                if (canOpenLedger)
                  IconButton(
                    tooltip: appTr('Làm mới dữ liệu'),
                    icon: const Icon(
                      Icons.refresh,
                      size: 20,
                      color: AppColors.inkSecondary,
                    ),
                    onPressed: () => ref.invalidate(
                      eventSettlementsProvider(widget.eventId),
                    ),
                  ),
                if (canOpenSettlementLock)
                  IconButton(
                    tooltip: appTr('Kiểm tra Khóa Sổ Sự Kiện'),
                    icon: const Icon(
                      Icons.lock_clock_outlined,
                      size: 20,
                      color: primaryColor,
                    ),
                    onPressed: () {
                      context.push('/events/${widget.eventId}/lock');
                    },
                  ),
                const SizedBox(width: 4),
              ],
              bottom: tabBar,
            ),
      body: isInsideShell
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    border: Border(bottom: BorderSide(color: AppColors.border)),
                    boxShadow: AppShadows.cardShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                        child: Row(
                          children: [
                            if (canOpenLedger)
                              IconButton(
                                tooltip: appTr('Quay lại'),
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(
                                  Icons.arrow_back_ios_new,
                                  size: 18,
                                  color: AppColors.ink,
                                ),
                                onPressed: () =>
                                    Navigator.of(context).maybePop(),
                              ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    appTr('Đối Soát & Quyết Toán Chi Tiêu'),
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
                                    widget.eventName ??
                                        appTr('Sự kiện ID: ${widget.eventId}'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: AppTypography.sans,
                                      fontSize: 11.5,
                                      color: AppColors.inkSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: appTr('Làm mới dữ liệu'),
                              icon: const Icon(
                                Icons.refresh,
                                size: 20,
                                color: AppColors.inkSecondary,
                              ),
                              onPressed: () => ref.invalidate(
                                eventSettlementsProvider(widget.eventId),
                              ),
                            ),
                            if (canOpenSettlementLock)
                              IconButton(
                                tooltip: appTr('Kiểm tra Khóa Sổ Sự Kiện'),
                                icon: const Icon(
                                  Icons.lock_clock_outlined,
                                  size: 20,
                                  color: primaryColor,
                                ),
                                onPressed: () {
                                  context.push(
                                    '/events/${widget.eventId}/lock',
                                  );
                                },
                              ),
                          ],
                        ),
                      ),
                      tabBar,
                    ],
                  ),
                ),
                Expanded(child: auditContent),
              ],
            )
          : auditContent,
    );
  }

  Tab _buildTabWithCount(String label, int? count, Color badgeColor) {
    return Tab(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          if (count != null && count > 0) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: badgeColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAuditList(List<AdvanceSettlementAuditItem> list) {
    if (list.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.inventory_2_outlined,
                size: 48,
                color: Colors.grey.shade400,
              ),
              const SizedBox(height: 12),
              Text(
                appTr('Không có hồ sơ quyết toán nào trong danh mục này'),
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF6B5E55),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: list.length,
      itemBuilder: (ctx, idx) {
        return _buildAuditCard(list[idx]);
      },
    );
  }

  Widget _buildAuditCard(AdvanceSettlementAuditItem item) {
    final adv = item.advance;
    final stm = item.settlement;
    final isNeedsExplanation = item.isNeedsExplanation;
    final isPendingReview = item.isPendingReview;
    final isSettled = item.isSettled;
    final session = ref.watch(dualRbacSessionProvider);
    final event = session.accountId.isNotEmpty
        ? ref.watch(eventDetailsProvider(widget.eventId)).value
        : null;
    final isSelfAdvance =
        session.memberId.isNotEmpty &&
        session.memberId == adv.recipientMemberId;
    final hasTreasurerPermission =
        event != null &&
        session.canDisburseAdvanceVoucher(
          isClosed: event.isClosed,
          eventId: widget.eventId,
          personnel: event.personnel,
        );
    final canReview = hasTreasurerPermission && !isSelfAdvance;
    final isSelfTreasurer = hasTreasurerPermission && isSelfAdvance;
    final canSubmit =
        event != null &&
        !event.isClosed &&
        (session.isAdmin ||
            session.isClanHead ||
            (session.memberId.isNotEmpty &&
                session.memberId == adv.recipientMemberId) ||
            session.canCreateAdvanceVoucher(
              isClosed: event.isClosed,
              eventId: widget.eventId,
              personnel: event.personnel,
            )) &&
        adv.status != AdvanceVoucherStatusEnum.pendingDisbursement &&
        adv.status != AdvanceVoucherStatusEnum.cancelled;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isNeedsExplanation
              ? dangerColor
              : (isPendingReview
                    ? amberColor.withAlpha(150)
                    : const Color(0xFFEADBCE)),
          width: isNeedsExplanation ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(isNeedsExplanation ? 12 : 5),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Banner Cảnh Báo Chặn Khóa Sổ nếu là NeedsExplanation (Task #196)
          if (isNeedsExplanation)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: const BoxDecoration(
                color: Color(0xFFFFDAD6),
                borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.report_problem_rounded,
                    color: dangerColor,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      appTr(
                        'CHẶN KHÓA SỔ — Khoản chi này đang yêu cầu giải trình minh chứng',
                      ),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: dangerColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Header Card: Mã phiếu & Status badges
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.receipt_outlined,
                          size: 16,
                          color: AppColors.inkMuted,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            adv.advanceVoucherId,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.mono(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                        if (stm != null) ...[
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              '(${stm.settlementVoucherId})',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.mono(
                                fontSize: 11,
                                color: AppColors.inkMuted,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    _buildStatusBadge(item),
                  ],
                ),

                const SizedBox(height: 8),

                // 2. Tên Task & Người nhận
                Text(
                  adv.taskName ?? appTr('Hạng mục sự kiện'),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.person_outline,
                      size: 14,
                      color: AppColors.inkMuted,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        appTr(
                          'Người nhận: ${adv.recipientMemberName ?? adv.recipientMemberId}',
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // 3. Khối số liệu so sánh: Tạm ứng - Thực chi - Chênh lệch (Task #193)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.canvas,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              appTr('Tạm ứng ban đầu'),
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.inkMuted,
                              ),
                            ),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                adv.formattedAdvanceAmount,
                                style: AppTypography.mono(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.ink,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(height: 28, width: 1, color: AppColors.border),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(left: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                appTr('Thực chi thực tế'),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.inkMuted,
                                ),
                              ),
                              const SizedBox(height: 2),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  item.settlement != null
                                      ? AppFormatters.formatVnd(
                                          item.actualExpenseAmount.round(),
                                        )
                                      : appTr('Chưa nộp'),
                                  style: AppTypography.mono(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: item.settlement != null
                                        ? primaryColor
                                        : AppColors.inkMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Container(height: 28, width: 1, color: AppColors.border),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(left: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.isDeficit
                                    ? (isSettled
                                          ? appTr('Đã chi bù')
                                          : appTr('Cần chi bù'))
                                    : (item.isRefund
                                          ? (isSettled
                                                ? appTr('Đã hoàn ứng')
                                                : appTr('Cần hoàn ứng'))
                                          : appTr('Chênh lệch')),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: item.isDeficit
                                      ? amberColor
                                      : (item.isRefund
                                            ? emeraldColor
                                            : AppColors.inkMuted),
                                ),
                              ),
                              const SizedBox(height: 2),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  item.settlement != null
                                      ? AppFormatters.formatVnd(
                                          item.differenceAmount.abs().round(),
                                        )
                                      : '0 đ',
                                  style: AppTypography.mono(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: item.isDeficit
                                        ? amberColor
                                        : (item.isRefund
                                              ? emeraldColor
                                              : AppColors.inkMuted),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // 4. Lý do từ chối (nếu có - Task #196)
                if (stm?.rejectionReason != null &&
                    stm!.rejectionReason!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF1F0),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFFFA39E)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.info_outline,
                          color: dangerColor,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                appTr('Lý do yêu cầu giải trình:'),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: dangerColor,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                stm.rejectionReason!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF1F1610),
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // 5. Ghi chú chi tiêu của thành viên
                if (stm?.expenseNotes != null &&
                    stm!.expenseNotes!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.notes,
                        size: 14,
                        color: Color(0xFF8A7A70),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          appTr('Giải trình chi: ${stm.expenseNotes!}'),
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF4B5563),
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],

                // 6. Minh chứng / Ảnh hóa đơn (Task #190, Task #193)
                if (stm != null && stm.invoiceAttachmentUrls.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    appTr('Minh chứng hóa đơn đính kèm:'),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1F1610),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: stm.invoiceAttachmentUrls.map((url) {
                      final fileName = _storedReceiptFileName(url);
                      final isStoredPdf =
                          fileName != null && fileName.endsWith('.pdf');
                      return InkWell(
                        onTap: isStoredPdf
                            ? () => _downloadReceiptPdf(
                                stm.settlementVoucherId,
                                fileName,
                              )
                            : () => _showImagePreview(
                                context,
                                stm.settlementVoucherId,
                                url,
                              ),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFD6C7BC)),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: isStoredPdf
                                ? const Icon(Icons.picture_as_pdf_outlined)
                                : _receiptImage(
                                    stm.settlementVoucherId,
                                    url,
                                    fit: BoxFit.cover,
                                    error: const Center(
                                      child: Icon(
                                        Icons.image_outlined,
                                        color: Color(0xFF8A7A70),
                                        size: 24,
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],

                const SizedBox(height: 14),

                // 7. Action Bar theo nghiệp vụ
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.end,
                  children: [
                    // Nút nộp hồ sơ quyết toán (dành cho người nhận hoặc cập nhật)
                    if (canSubmit && !isSettled && !item.isAwaitingBalance)
                      OutlinedButton.icon(
                        onPressed: () async {
                          final ok = await SubmitSettlementDialog.show(
                            context,
                            voucher: adv,
                            initialSettlement: stm,
                          );
                          if (ok == true && mounted) {
                            ref.invalidate(
                              eventSettlementsProvider(widget.eventId),
                            );
                            _tabController.animateTo(1);
                          }
                        },
                        icon: const Icon(Icons.upload_file_outlined, size: 14),
                        label: Text(
                          isNeedsExplanation
                              ? appTr('Gửi lại chứng từ')
                              : (stm == null
                                    ? appTr('Nộp quyết toán')
                                    : appTr('Cập nhật chứng từ')),
                          style: const TextStyle(fontSize: 12),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: primaryColor,
                          side: const BorderSide(color: primaryColor),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),

                    if (isSelfTreasurer &&
                        (isPendingReview || item.isAwaitingBalance))
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: amberColor.withAlpha(140),
                            width: 0.8,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.info_outline,
                              size: 14,
                              color: Color(0xFF92400E),
                            ),
                            SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                appTr(
                                  'Không thể tự đối soát khoản tạm ứng của chính mình (cần Thủ quỹ khác / Trưởng tộc duyệt)',
                                ),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF92400E),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    if (canReview && isPendingReview) ...[
                      // Nút Từ chối chứng từ (Task #196)
                      OutlinedButton.icon(
                        onPressed: () async {
                          final ok = await RejectSettlementDialog.show(
                            context,
                            advanceVoucherId: adv.advanceVoucherId,
                            taskName: adv.taskName,
                            recipientName: adv.recipientMemberName,
                            advanceAmount: adv.advanceAmount.toDouble(),
                          );
                          if (ok == true) {
                            ref.invalidate(
                              eventSettlementsProvider(widget.eventId),
                            );
                          }
                        },
                        icon: const Icon(Icons.close_rounded, size: 14),
                        label: Text(
                          appTr('Từ chối'),
                          style: TextStyle(fontSize: 12),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: dangerColor,
                          side: const BorderSide(color: dangerColor),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),

                      // Nút Duyệt quyết toán (Task #193)
                      ElevatedButton.icon(
                        onPressed:
                            item.actualExpenseAmount > 0 &&
                                !(item.settlement?.invoiceAttachmentUrls.any(
                                      (r) => _storedReceiptFileName(r) != null,
                                    ) ??
                                    false)
                            ? null
                            : () => _handleReconcileDirect(context, item),
                        icon: const Icon(Icons.check_rounded, size: 14),
                        label: Text(
                          appTr('Duyệt quyết toán'),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: emeraldColor,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ],

                    // Nút xác nhận thu hồi tiền thừa hoặc chi bù tiền thiếu (Task #199)
                    if (canReview && stm != null && item.isAwaitingBalance) ...[
                      ElevatedButton.icon(
                        onPressed: () async {
                          final ok = await ConfirmSettlementBalanceDialog.show(
                            context,
                            settlement: stm,
                          );
                          if (ok == true && mounted) {
                            ref.invalidate(
                              eventSettlementsProvider(widget.eventId),
                            );
                            _tabController.animateTo(4);
                          }
                        },
                        icon: Icon(
                          item.isDeficit
                              ? Icons.add_card
                              : Icons.account_balance_wallet,
                          size: 14,
                        ),
                        label: Text(
                          item.isDeficit
                              ? appTr('Xác nhận chi bù')
                              : appTr('Xác nhận hoàn ứng'),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: item.isDeficit
                              ? amberColor
                              : emeraldColor,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ],

                    // Đã tất toán
                    if (isSettled)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: emeraldColor, width: 0.8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.check_circle,
                              color: emeraldColor,
                              size: 14,
                            ),
                            SizedBox(width: 4),
                            Text(
                              appTr('Đã Hoàn Tất Tất Toán'),
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.bold,
                                color: emeraldColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(AdvanceSettlementAuditItem item) {
    if (item.isNeedsExplanation) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: const Color(0xFFFFDAD6),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFFFCA5A5), width: 0.8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.report_problem_outlined, color: dangerColor, size: 12),
            SizedBox(width: 4),
            Text(
              appTr('Cần giải trình'),
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.bold,
                color: dangerColor,
              ),
            ),
          ],
        ),
      );
    }

    if (item.isSettled) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: const Color(0xFFDCFCE7),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFF4ADE80), width: 0.8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle_outline, color: emeraldColor, size: 12),
            SizedBox(width: 4),
            Text(
              appTr('Đã hoàn tất'),
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.bold,
                color: emeraldColor,
              ),
            ),
          ],
        ),
      );
    }

    if (item.isPendingReview || item.isAwaitingBalance) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF3C7),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFFF59E0B), width: 0.8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.hourglass_top, color: amberColor, size: 12),
            const SizedBox(width: 4),
            Text(
              item.isAwaitingBalance
                  ? appTr('Chờ hoàn/bù')
                  : appTr('Chờ đối soát'),
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.bold,
                color: amberColor,
              ),
            ),
          ],
        ),
      );
    }

    final advStatus = item.advance.status;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: advStatus.badgeBackgroundColor,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: advStatus.badgeBorderColor, width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(advStatus.icon, color: advStatus.badgeTextColor, size: 12),
          const SizedBox(width: 4),
          Text(
            advStatus.displayName,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.bold,
              color: advStatus.badgeTextColor,
            ),
          ),
        ],
      ),
    );
  }
}
