import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/error_message_box.dart';
import '../../data/models/advance_voucher_models.dart';
import '../../data/models/settlement_models.dart';
import '../providers/settlement_providers.dart';
import '../widgets/confirm_settlement_balance_dialog.dart';
import '../widgets/reject_settlement_dialog.dart';
import '../widgets/submit_settlement_dialog.dart';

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

  static const Color primaryColor = Color(0xFF8B1E1E); // Đỏ huyết dụ
  static const Color backgroundColor = Color(0xFFFAF9F6); // Trắng ngà
  static const Color dangerColor = Color(0xFFBA1A1A); // Đỏ cờ chặn
  static const Color amberColor = Color(0xFFB45309);
  static const Color emeraldColor = Color(0xFF047857);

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

  void _showImagePreview(BuildContext context, String imageUrl) {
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
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => Container(
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.broken_image_rounded,
                            size: 48, color: dangerColor),
                        SizedBox(height: 12),
                        Text('Không thể tải hình ảnh hóa đơn',
                            style: TextStyle(fontWeight: FontWeight.bold)),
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
    await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final actual = item.settlement?.actualExpenseAmount ??
            item.advance.advanceAmount.toDouble();
        final actualCtrl = TextEditingController(
          text: NumberFormat('#,###', 'vi_VN').format(actual.round()),
        );
        final notesCtrl = TextEditingController(
          text: item.settlement?.expenseNotes ?? '',
        );

        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.fact_check_rounded, color: emeraldColor, size: 22),
              SizedBox(width: 8),
              Text('Duyệt Đối Soát Quyết Toán',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Xác nhận duyệt chứng từ hợp lệ cho phiếu tạm ứng ${item.advance.advanceVoucherId}.',
                  style: const TextStyle(fontSize: 13, color: Color(0xFF6B5E55)),
                ),
                const SizedBox(height: 14),
                const Text('Số tiền thực chi được duyệt (VNĐ):',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                TextField(
                  controller: actualCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    suffixText: 'đ',
                    border: OutlineInputBorder(),
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
                const SizedBox(height: 12),
                const Text('Ghi chú của Thủ quỹ:',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                TextField(
                  controller: notesCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    hintText: 'Nhập ghi chú đối soát...',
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
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: () async {
                final clean =
                    actualCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
                final amount = double.tryParse(clean);
                Navigator.pop(ctx, true);

                try {
                  final controller =
                      ref.read(settlementActionControllerProvider);
                  await controller.reconcileSettlement(
                    ReconcileSettlementRequestDto(
                      advanceVoucherId: item.advance.advanceVoucherId,
                      actualExpenseAmount: amount,
                      expenseNotes: notesCtrl.text.trim().isNotEmpty
                          ? notesCtrl.text.trim()
                          : null,
                    ),
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        backgroundColor: emeraldColor,
                        content: Text('Đã duyệt đối soát quyết toán thành công!'),
                      ),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    showErrorMessageBox(
                      context: context,
                      error: e,
                      title: 'Đối soát thất bại',
                    );
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: emeraldColor,
                foregroundColor: Colors.white,
              ),
              child: const Text('Xác nhận Duyệt'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final auditListAsync = ref.watch(eventSettlementsProvider(widget.eventId));

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new,
              size: 18, color: Color(0xFF1A1C1A)),
          onPressed: () => context.pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Đối Soát & Quyết Toán Chi Tiêu',
              style: TextStyle(
                fontFamily: 'Be Vietnam Pro',
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A1C1A),
              ),
            ),
            Text(
              widget.eventName != null
                  ? widget.eventName!
                  : 'Sự kiện ID: ${widget.eventId}',
              style: const TextStyle(
                fontFamily: 'Be Vietnam Pro',
                fontSize: 11,
                color: Color(0xFF6B5E55),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Làm mới dữ liệu',
            icon: const Icon(Icons.refresh, size: 20, color: Color(0xFF6B5E55)),
            onPressed: () =>
                ref.invalidate(eventSettlementsProvider(widget.eventId)),
          ),
          IconButton(
            tooltip: 'Thẩm định Khóa Sổ Sự Kiện',
            icon: const Icon(Icons.lock_clock_outlined,
                size: 20, color: primaryColor),
            onPressed: () {
              context.push('/events/${widget.eventId}/lock');
            },
          ),
          const SizedBox(width: 4),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: primaryColor,
          unselectedLabelColor: const Color(0xFF6B5E55),
          indicatorColor: primaryColor,
          indicatorWeight: 3,
          labelStyle: const TextStyle(
            fontFamily: 'Be Vietnam Pro',
            fontSize: 12.5,
            fontWeight: FontWeight.bold,
          ),
          tabs: [
            const Tab(text: 'Tất cả'),
            _buildTabWithCount(
              'Chờ đối soát',
              auditListAsync.value
                  ?.where((i) =>
                      i.advance.status == AdvanceVoucherStatusEnum.choDoiSoat ||
                      i.settlement?.settlementStatus ==
                          ExpenseSettlementStatusEnum.choDoiSoat)
                  .length,
              amberColor,
            ),
            _buildTabWithCount(
              'Cần giải trình',
              auditListAsync.value?.where((i) => i.isNeedsExplanation).length,
              dangerColor,
            ),
            _buildTabWithCount(
              'Chờ hoàn/bù',
              auditListAsync.value
                  ?.where((i) =>
                      !i.isSettled &&
                      i.settlement?.settlementStatus ==
                          ExpenseSettlementStatusEnum.valid &&
                      !i.isExactMatch)
                  .length,
              emeraldColor,
            ),
            const Tab(text: 'Đã tất toán'),
          ],
        ),
      ),
      body: auditListAsync.when(
        loading: () => const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(strokeWidth: 2.5, color: primaryColor),
              SizedBox(height: 12),
              Text('Đang tải danh sách hồ sơ quyết toán từ máy chủ...',
                  style: TextStyle(fontSize: 12, color: Color(0xFF6B5E55))),
            ],
          ),
        ),
        error: (err, st) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline_rounded,
                    size: 48, color: dangerColor),
                const SizedBox(height: 12),
                const Text(
                  'Không thể tải dữ liệu quyết toán từ máy chủ',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  err.toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12, color: Color(0xFF6B5E55)),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () =>
                      ref.invalidate(eventSettlementsProvider(widget.eventId)),
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Thử lại'),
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
              _buildAuditList(items
                  .where((i) =>
                      i.advance.status == AdvanceVoucherStatusEnum.choDoiSoat ||
                      i.settlement?.settlementStatus ==
                          ExpenseSettlementStatusEnum.choDoiSoat)
                  .toList()),
              _buildAuditList(
                  items.where((i) => i.isNeedsExplanation).toList()),
              _buildAuditList(items
                  .where((i) =>
                      !i.isSettled &&
                      i.settlement?.settlementStatus ==
                          ExpenseSettlementStatusEnum.valid &&
                      !i.isExactMatch)
                  .toList()),
              _buildAuditList(items.where((i) => i.isSettled).toList()),
            ],
          );
        },
      ),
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
              Icon(Icons.inventory_2_outlined,
                  size: 48, color: Colors.grey.shade400),
              const SizedBox(height: 12),
              const Text(
                'Không có hồ sơ quyết toán nào trong danh mục này',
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
    final isPendingReview = adv.status == AdvanceVoucherStatusEnum.choDoiSoat ||
        stm?.settlementStatus == ExpenseSettlementStatusEnum.choDoiSoat;
    final isSettled = item.isSettled;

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
                borderRadius:
                    BorderRadius.vertical(top: Radius.circular(14)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.report_problem_rounded,
                      color: dangerColor, size: 16),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'CHẶN KHÓA SỔ — Khoản chi này đang yêu cầu giải trình minh chứng',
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.receipt_outlined,
                            size: 16, color: Color(0xFF8A7A70)),
                        const SizedBox(width: 6),
                        Text(
                          adv.advanceVoucherId,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1F1610),
                          ),
                        ),
                        if (stm != null) ...[
                          const SizedBox(width: 6),
                          Text(
                            '(${stm.settlementVoucherId})',
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 11,
                              color: Color(0xFF8A7A70),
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
                  adv.taskName ?? 'Hạng mục sự kiện',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1F1610),
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.person_outline,
                        size: 14, color: Color(0xFF8A7A70)),
                    const SizedBox(width: 4),
                    Text(
                      'Người nhận: ${adv.recipientMemberName ?? adv.recipientMemberId}',
                      style: const TextStyle(
                          fontSize: 12, color: Color(0xFF6B5E55)),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // 3. Khối số liệu so sánh: Tạm ứng - Thực chi - Chênh lệch (Task #193)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9F8F6),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE8E4DF)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Tạm ứng ban đầu',
                                style: TextStyle(
                                    fontSize: 11, color: Color(0xFF8A7A70))),
                            const SizedBox(height: 2),
                            Text(
                              adv.formattedAdvanceAmount,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1F1610),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        height: 28,
                        width: 1,
                        color: const Color(0xFFE8E4DF),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(left: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Thực chi thực tế',
                                  style: TextStyle(
                                      fontSize: 11, color: Color(0xFF8A7A70))),
                              const SizedBox(height: 2),
                              Text(
                                item.actualExpenseAmount > 0
                                    ? AppFormatters.formatVnd(
                                        item.actualExpenseAmount.round())
                                    : 'Chưa nộp',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: item.actualExpenseAmount > 0
                                      ? primaryColor
                                      : const Color(0xFF8A7A70),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Container(
                        height: 28,
                        width: 1,
                        color: const Color(0xFFE8E4DF),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(left: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.isDeficit
                                    ? 'Cần chi bù'
                                    : (item.isRefund ? 'Cần hoàn ứng' : 'Chênh lệch'),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: item.isDeficit
                                      ? amberColor
                                      : (item.isRefund
                                          ? emeraldColor
                                          : const Color(0xFF8A7A70)),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                item.actualExpenseAmount > 0
                                    ? AppFormatters.formatVnd(
                                        item.differenceAmount.abs().round())
                                    : '0 đ',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: item.isDeficit
                                      ? amberColor
                                      : (item.isRefund
                                          ? emeraldColor
                                          : const Color(0xFF8A7A70)),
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
                        const Icon(Icons.info_outline,
                            color: dangerColor, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Lý do yêu cầu giải trình:',
                                  style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: dangerColor)),
                              const SizedBox(height: 2),
                              Text(
                                stm.rejectionReason!,
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF1F1610),
                                    height: 1.3),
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
                      const Icon(Icons.notes,
                          size: 14, color: Color(0xFF8A7A70)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Giải trình chi: ${stm.expenseNotes!}',
                          style: const TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF4B5563),
                              fontStyle: FontStyle.italic),
                        ),
                      ),
                    ],
                  ),
                ],

                // 6. Minh chứng / Ảnh hóa đơn (Task #190, Task #193)
                if (stm != null && stm.invoiceAttachmentUrls.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text('Minh chứng hóa đơn đính kèm:',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1F1610))),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: stm.invoiceAttachmentUrls.map((url) {
                      return InkWell(
                        onTap: () => _showImagePreview(context, url),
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
                            child: Image.network(
                              url,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const Center(
                                child: Icon(Icons.image_outlined,
                                    color: Color(0xFF8A7A70), size: 24),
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    // Nút nộp hồ sơ quyết toán (dành cho người nhận hoặc cập nhật)
                    if (!isSettled)
                      OutlinedButton.icon(
                        onPressed: () async {
                          final ok = await SubmitSettlementDialog.show(
                            context,
                            voucher: adv,
                            initialSettlement: stm,
                          );
                          if (ok == true) {
                            ref.invalidate(
                                eventSettlementsProvider(widget.eventId));
                          }
                        },
                        icon: const Icon(Icons.upload_file_outlined, size: 14),
                        label: Text(
                          stm == null ? 'Nộp quyết toán' : 'Cập nhật chứng từ',
                          style: const TextStyle(fontSize: 12),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: primaryColor,
                          side: const BorderSide(color: primaryColor),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),

                    const SizedBox(width: 8),

                    // Nếu đang Chờ đối soát hoặc Cần giải trình -> Nút Từ chối & Duyệt
                    if (isPendingReview || isNeedsExplanation) ...[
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
                                eventSettlementsProvider(widget.eventId));
                          }
                        },
                        icon: const Icon(Icons.close_rounded, size: 14),
                        label: const Text('Từ chối',
                            style: TextStyle(fontSize: 12)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: dangerColor,
                          side: const BorderSide(color: dangerColor),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Nút Duyệt quyết toán (Task #193)
                      ElevatedButton.icon(
                        onPressed: () => _handleReconcileDirect(context, item),
                        icon: const Icon(Icons.check_rounded, size: 14),
                        label: const Text('Duyệt quyết toán',
                            style: TextStyle(
                                fontSize: 12, fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: emeraldColor,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ],

                    // Nút xác nhận thu hồi tiền thừa hoặc chi bù tiền thiếu (Task #199)
                    if (stm != null &&
                        stm.settlementStatus ==
                            ExpenseSettlementStatusEnum.valid &&
                        !isSettled &&
                        !item.isExactMatch) ...[
                      ElevatedButton.icon(
                        onPressed: () async {
                          final ok = await ConfirmSettlementBalanceDialog.show(
                            context,
                            settlement: stm,
                          );
                          if (ok == true) {
                            ref.invalidate(
                                eventSettlementsProvider(widget.eventId));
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
                              ? 'Xác nhận chi bù'
                              : 'Xác nhận hoàn ứng',
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              item.isDeficit ? amberColor : emeraldColor,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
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
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: emeraldColor, width: 0.8),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.check_circle,
                                color: emeraldColor, size: 14),
                            SizedBox(width: 4),
                            Text(
                              'Đã Hoàn Tất Tất Toán',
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
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.report_problem_outlined, color: dangerColor, size: 12),
            SizedBox(width: 4),
            Text(
              'Cần giải trình',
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
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle_outline, color: emeraldColor, size: 12),
            SizedBox(width: 4),
            Text(
              'Đã tất toán',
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

    if (item.hasReceiptsSubmitted) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF3C7),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFFF59E0B), width: 0.8),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.hourglass_top, color: amberColor, size: 12),
            SizedBox(width: 4),
            Text(
              'Chờ đối soát',
              style: TextStyle(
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
