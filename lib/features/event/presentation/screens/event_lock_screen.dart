import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/error_message_box.dart';
import '../../data/models/event_budget_models.dart';
import '../../data/models/event_lock_precheck_models.dart';
import '../providers/event_lock_providers.dart';
import '../providers/event_providers.dart';

/// Màn hình Thẩm Định Điều Kiện & Khóa Sổ Sự Kiện (Task #202, #205, #208 - US-57, US-13, US-58).
class EventLockScreen extends ConsumerStatefulWidget {
  final String eventId;

  const EventLockScreen({
    super.key,
    required this.eventId,
  });

  @override
  ConsumerState<EventLockScreen> createState() => _EventLockScreenState();
}

class _EventLockScreenState extends ConsumerState<EventLockScreen> {
  static const Color primaryColor = Color(0xFF8B1E1E); // Đỏ huyết dụ
  static const Color backgroundColor = Color(0xFFFAF9F6); // Trắng ngà
  static const Color dangerColor = Color(0xFFBA1A1A); // Đỏ chặn
  static const Color emeraldColor = Color(0xFF047857); // Xanh lục đạt
  static const Color amberColor = Color(0xFFB45309);

  bool _isClosing = false;
  bool _justClosed = false;

  Future<void> _handleCloseEvent() async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.lock_rounded, color: primaryColor, size: 24),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Xác Nhận Khóa Sổ Sự Kiện',
                style: TextStyle(
                  fontFamily: 'Be Vietnam Pro',
                  fontSize: 16.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '⚠️ LƯU Ý BẢO MẬT & BẤT BIẾN (US-13, US-58):',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: primaryColor,
              ),
            ),
            SizedBox(height: 8),
            Text(
              '1. Sau khi khóa sổ, toàn bộ quyền thêm, sửa, xóa các khoản thu chi, tạm ứng và phân công của sự kiện sẽ chuyển vĩnh viễn sang trạng thái CHỈ ĐỌC (Read-Only).\n'
              '2. Hệ thống sẽ tự động chốt số liệu và phát sinh bản ghi KẾT CHUYỂN THẶNG DƯ (Surplus Transfer) vào Quỹ Chung của Dòng họ trên Sổ Cái Bất Biến (IMMUTABLE_LEDGER).\n\n'
              'Bạn có chắc chắn muốn tiến hành khóa sổ sự kiện này?',
              style: TextStyle(fontSize: 12.5, height: 1.45, color: Color(0xFF1F1610)),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Xem lại'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Xác Nhận Khóa Sổ',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isClosing = true);

    try {
      final controller = ref.read(eventLockControllerProvider);
      await controller.closeEvent(widget.eventId);

      if (mounted) {
        setState(() {
          _justClosed = true;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: emeraldColor,
            duration: Duration(seconds: 4),
            content: Row(
              children: [
                Icon(Icons.check_circle_outline, color: Colors.white, size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '🎉 Khóa sổ sự kiện thành công! Đã tự động kết chuyển thặng dư vào Quỹ Chung.',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        showErrorMessageBox(
          context: context,
          error: e,
          title: 'Khóa sổ sự kiện thất bại',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isClosing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final precheckAsync = ref.watch(eventLockPrecheckProvider(widget.eventId));
    final budgetAsync = ref.watch(eventBudgetSummaryProvider(widget.eventId));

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
              'Thẩm Định & Khóa Sổ Sự Kiện',
              style: TextStyle(
                fontFamily: 'Be Vietnam Pro',
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A1C1A),
              ),
            ),
            precheckAsync.when(
              data: (p) => Text(
                p.eventName,
                style: const TextStyle(
                  fontFamily: 'Be Vietnam Pro',
                  fontSize: 11,
                  color: Color(0xFF6B5E55),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              loading: () => const Text('Đang quét điều kiện...',
                  style: TextStyle(fontSize: 11, color: Color(0xFF6B5E55))),
              error: (_, _) => Text('Sự kiện ID: ${widget.eventId}',
                  style: const TextStyle(fontSize: 11, color: Color(0xFF6B5E55))),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Quét lại điều kiện',
            icon: const Icon(Icons.refresh, size: 20, color: Color(0xFF6B5E55)),
            onPressed: () {
              ref.invalidate(eventLockPrecheckProvider(widget.eventId));
              ref.invalidate(eventBudgetSummaryProvider(widget.eventId));
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: precheckAsync.when(
        loading: () => const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(strokeWidth: 2.5, color: primaryColor),
              SizedBox(height: 12),
              Text(
                'Hệ thống đang quét toàn diện điều kiện khóa sổ sự kiện (US-57)...',
                style: TextStyle(fontSize: 12.5, color: Color(0xFF6B5E55)),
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
                const Icon(Icons.error_outline_rounded,
                    size: 48, color: dangerColor),
                const SizedBox(height: 12),
                const Text(
                  'Không thể kiểm tra điều kiện khóa sổ sự kiện',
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
                  onPressed: () {
                    ref.invalidate(eventLockPrecheckProvider(widget.eventId));
                  },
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
        data: (precheck) {
          final isAlreadyClosed =
              precheck.status.toLowerCase() == 'closed' || _justClosed;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 840),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. Thẻ Trạng Thái Khóa Sổ / Banner Thành Công Thặng Dư (Task #208 - US-58)
                    if (isAlreadyClosed)
                      budgetAsync.when(
                        data: (budget) => _buildClosedSuccessCard(budget),
                        loading: () => _buildClosedSimpleBanner(),
                        error: (_, _) => _buildClosedSimpleBanner(),
                      )
                    else
                      _buildPrecheckStatusBanner(precheck),

                    const SizedBox(height: 20),

                    // 2. Checklist 3 Điều Kiện Tiền Thẩm Định (Task #202 - US-57)
                    const Text(
                      'Checklist Thẩm Định Điều Kiện Khóa Sổ (US-57)',
                      style: TextStyle(
                        fontFamily: 'Be Vietnam Pro',
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1F1610),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Điều kiện 1: Toàn bộ chứng từ chi hợp lệ (0 khoản NeedsExplanation)
                    _buildChecklistCriterion(
                      title: '1. Không còn chứng từ chi bị từ chối / cần giải trình',
                      subtitle:
                          'Tất cả chứng từ chi tiêu thực tế đã được thủ quỹ thẩm định hợp lệ.',
                      isPassed: precheck.needsExplanationCount == 0,
                      blockingCount: precheck.needsExplanationCount,
                      blockingDetailsWidget: precheck.needsExplanationCount > 0
                          ? _buildNeedsExplanationList(
                              precheck.needsExplanationVouchers)
                          : null,
                    ),

                    const SizedBox(height: 12),

                    // Điều kiện 2: Toàn bộ phiếu tạm ứng đã được tất toán (0 phiếu chưa tất toán)
                    _buildChecklistCriterion(
                      title: '2. Toàn bộ phiếu tạm ứng đã tất toán hoàn tất',
                      subtitle:
                          'Không còn khoản tạm ứng nào đang lưu động chưa nộp chứng từ hoặc chưa hoàn ứng.',
                      isPassed: precheck.unsettledAdvanceCount == 0,
                      blockingCount: precheck.unsettledAdvanceCount,
                      blockingDetailsWidget: precheck.unsettledAdvanceCount > 0
                          ? _buildUnsettledAdvancesList(
                              precheck.unsettledAdvanceVouchers)
                          : null,
                    ),

                    const SizedBox(height: 12),

                    // Điều kiện 3: Toàn bộ công việc sự kiện đã hoàn thành (0 task chưa xong)
                    _buildChecklistCriterion(
                      title: '3. Toàn bộ công việc tổ chức sự kiện đã hoàn thành',
                      subtitle:
                          'Tất cả hạng mục hậu cần, lễ tế, khánh tiết đã chuyển trạng thái Done.',
                      isPassed: precheck.uncompletedTaskCount == 0,
                      blockingCount: precheck.uncompletedTaskCount,
                      blockingDetailsWidget: precheck.uncompletedTaskCount > 0
                          ? _buildUncompletedTasksList(precheck.uncompletedTasks)
                          : null,
                    ),

                    const SizedBox(height: 24),

                    // 3. Nút Khóa Sổ Sự Kiện với xác thực 2 lớp (Task #205 - US-13)
                    if (!isAlreadyClosed) ...[
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFEADBCE)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withAlpha(5),
                              blurRadius: 10,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Icon(
                                  precheck.canClose
                                      ? Icons.lock_open_rounded
                                      : Icons.lock_clock_rounded,
                                  color: precheck.canClose
                                      ? emeraldColor
                                      : dangerColor,
                                  size: 24,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        precheck.canClose
                                            ? 'Sẵn sàng khóa sổ sự kiện'
                                            : 'Chưa đủ điều kiện khóa sổ sự kiện',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: precheck.canClose
                                              ? emeraldColor
                                              : dangerColor,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        precheck.canClose
                                            ? 'Tất cả các điều kiện đều đã thỏa mãn. Trưởng ban tổ chức hoặc Trưởng tộc có thể bấm khóa sổ.'
                                            : 'Vui lòng xử lý toàn bộ các điểm nghẽn màu đỏ phía trên để kích hoạt quyền khóa sổ.',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF6B5E55),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: precheck.canClose && !_isClosing
                                    ? _handleCloseEvent
                                    : null,
                                icon: _isClosing
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(Icons.lock_rounded, size: 18),
                                label: Text(
                                  _isClosing
                                      ? 'Đang khóa sổ và kết chuyển thặng dư...'
                                      : 'Khóa Sổ Sự Kiện (Chuyển Sang Read-Only)',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: primaryColor,
                                  foregroundColor: Colors.white,
                                  disabledBackgroundColor:
                                      Colors.grey.shade300,
                                  disabledForegroundColor:
                                      Colors.grey.shade600,
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 20),

                    // 4. Báo Cáo Quyết Toán Thu Chi Minh Bạch (Task #205 & Task #208)
                    budgetAsync.when(
                      data: (budget) => _buildTransparentBudgetReport(budget),
                      loading: () => const Center(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                      error: (_, _) => const SizedBox.shrink(),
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

  // Banner tiền thẩm định
  Widget _buildPrecheckStatusBanner(EventLockPrecheckModel precheck) {
    final canClose = precheck.canClose;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: canClose ? const Color(0xFFE8F5E9) : const Color(0xFFFFF1F0),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: canClose ? const Color(0xFF81C784) : const Color(0xFFFFA39E),
          width: 1.2,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            canClose
                ? Icons.check_circle_rounded
                : Icons.report_problem_rounded,
            color: canClose ? emeraldColor : dangerColor,
            size: 26,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  canClose
                      ? 'ĐỦ ĐIỀU KIỆN KHÓA SỔ SỰ KIỆN'
                      : 'CHƯA THỂ KHÓA SỔ — CÒN ${precheck.totalBlockingCount} ĐIỂM NGHẼN CẦN GIẢI QUYẾT',
                  style: TextStyle(
                    fontFamily: 'Be Vietnam Pro',
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: canClose ? emeraldColor : dangerColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  precheck.summaryMessage.isNotEmpty
                      ? precheck.summaryMessage
                      : (canClose
                          ? 'Mọi công việc, chứng từ chi tiêu và tạm ứng đều đã hoàn tất đối soát.'
                          : 'Hệ thống đã phát hiện các điểm nghẽn chặn khóa sổ theo quy định minh bạch tài chính gia tộc.'),
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF1F1610),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Thẻ chúc mừng kết chuyển thặng dư tự động vào Quỹ chung (Task #208 - US-58)
  Widget _buildClosedSuccessCard(EventBudgetSummaryModel budget) {
    // Thặng dư = Dự toán - Thực chi
    final surplus = budget.estimatedBudget - budget.totalActualExpenseAmount;
    final isSurplus = surplus > 0;
    final isDeficit = surplus < 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isSurplus
              ? [const Color(0xFF064E3B), const Color(0xFF047857)]
              : (isDeficit
                  ? [const Color(0xFF7C2D12), const Color(0xFFB45309)]
                  : [const Color(0xFF1E3A8A), const Color(0xFF2563EB)]),
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: (isSurplus ? emeraldColor : primaryColor).withAlpha(40),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(40),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.verified_rounded,
                    color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SỰ KIỆN ĐÃ ĐƯỢC KHÓA SỔ THÀNH CÔNG',
                      style: TextStyle(
                        fontFamily: 'Be Vietnam Pro',
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Toàn bộ quyền sửa đổi thu chi đã chuyển sang CHỈ ĐỌC (Read-Only)',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(color: Colors.white24, height: 1),
          const SizedBox(height: 16),

          // Thông điệp kết chuyển thặng dư (US-58)
          if (isSurplus) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.stars_rounded, color: Color(0xFFFDE047), size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'KẾT CHUYỂN THẶNG DƯ THÀNH CÔNG VÀO QUỸ CHUNG',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFFDE047),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Số tiền thặng dư ${AppFormatters.formatVnd(surplus.round())} đã được hệ thống tự động ghi nhận bản ghi "SurplusTransfer" vào Sổ Cái Bất Biến (IMMUTABLE_LEDGER) của Dòng họ.',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ] else if (isDeficit) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.warning_amber_rounded,
                    color: Color(0xFFFDE047), size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'SỰ KIỆN THÂM HỤT NGÂN SÁCH KHI KHÓA SỔ',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFFDE047),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Thực chi vượt dự toán ${AppFormatters.formatVnd(surplus.abs().round())}. Đã tạo đề xuất trình Hội đồng Trưởng tộc xem xét phương án bù quỹ.',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ] else ...[
            const Text(
              '⚖️ Ngân sách cân bằng hoàn hảo (Thực chi = Dự toán, chênh lệch 0 đ).',
              style: TextStyle(fontSize: 12, color: Colors.white),
            ),
          ],

          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => context.push('/contributions'),
              icon: const Icon(Icons.menu_book_rounded,
                  color: Colors.white, size: 16),
              label: const Text(
                'Xem Sổ Cái Bất Biến Dòng Họ',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
              style: TextButton.styleFrom(
                backgroundColor: Colors.white.withAlpha(30),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClosedSimpleBanner() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFDCFCE7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: emeraldColor),
      ),
      child: const Row(
        children: [
          Icon(Icons.verified_rounded, color: emeraldColor, size: 24),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Sự kiện đã được khóa sổ thành công (Read-Only). Đã tự động kết chuyển thặng dư.',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: emeraldColor,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Một mục điều kiện trong Checklist
  Widget _buildChecklistCriterion({
    required String title,
    required String subtitle,
    required bool isPassed,
    required int blockingCount,
    Widget? blockingDetailsWidget,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isPassed ? const Color(0xFFEADBCE) : const Color(0xFFFFA39E),
          width: isPassed ? 1.0 : 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(4),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: isPassed
                        ? emeraldColor.withAlpha(20)
                        : dangerColor.withAlpha(20),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isPassed ? Icons.check : Icons.close,
                    color: isPassed ? emeraldColor : dangerColor,
                    size: 16,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: isPassed
                              ? const Color(0xFF1F1610)
                              : dangerColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                            fontSize: 11, color: Color(0xFF6B5E55)),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: isPassed
                        ? const Color(0xFFDCFCE7)
                        : const Color(0xFFFFDAD6),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    isPassed ? 'ĐẠT' : 'CHẶN ($blockingCount)',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.bold,
                      color: isPassed ? emeraldColor : dangerColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (blockingDetailsWidget != null) ...[
            const Divider(height: 1, color: Color(0xFFEADBCE)),
            blockingDetailsWidget,
          ],
        ],
      ),
    );
  }

  // Danh sách chứng từ chi bị từ chối / cần giải trình (Task #196)
  Widget _buildNeedsExplanationList(
      List<PendingSettlementItemModel> vouchers) {
    return Container(
      color: const Color(0xFFFFF9F9),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Danh sách khoản chi bị từ chối / yêu cầu giải trình:',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.bold,
              color: dangerColor,
            ),
          ),
          const SizedBox(height: 8),
          ...vouchers.map((v) {
            return Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFFFA39E)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.report_problem_outlined,
                      size: 16, color: dangerColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${v.advanceVoucherId} — ${v.taskName}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1F1610),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Người nhận: ${v.recipientMemberName} | Thực chi: ${v.formattedActualExpense}',
                          style: const TextStyle(
                              fontSize: 11, color: Color(0xFF6B5E55)),
                        ),
                        if (v.rejectionReason.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            'Lý do từ chối: "${v.rejectionReason}"',
                            style: const TextStyle(
                              fontSize: 11,
                              color: dangerColor,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      context.push('/events/${widget.eventId}/settlements');
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: primaryColor,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    child: const Text('Xử lý ngay',
                        style: TextStyle(
                            fontSize: 11.5, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // Danh sách phiếu tạm ứng chưa tất toán
  Widget _buildUnsettledAdvancesList(List<UnsettledAdvanceItemModel> advances) {
    return Container(
      color: const Color(0xFFFFF9F9),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Danh sách phiếu tạm ứng chưa hoàn tất tất toán:',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.bold,
              color: dangerColor,
            ),
          ),
          const SizedBox(height: 8),
          ...advances.map((a) {
            return Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFFFA39E)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.paid_outlined, size: 16, color: amberColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${a.advanceVoucherId} — ${a.taskName}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1F1610),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Người nhận: ${a.recipientMemberName} | Tạm ứng: ${a.formattedAdvanceAmount}',
                          style: const TextStyle(
                              fontSize: 11, color: Color(0xFF6B5E55)),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      context.push('/events/${widget.eventId}/settlements');
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: primaryColor,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    child: const Text('Đối soát ngay',
                        style: TextStyle(
                            fontSize: 11.5, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // Danh sách công việc chưa xong
  Widget _buildUncompletedTasksList(List<UncompletedTaskItemModel> tasks) {
    return Container(
      color: const Color(0xFFFFF9F9),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Danh sách công việc chưa hoàn thành:',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.bold,
              color: dangerColor,
            ),
          ),
          const SizedBox(height: 8),
          ...tasks.map((t) {
            return Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFFFA39E)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.assignment_late_outlined,
                      size: 16, color: dangerColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.taskName,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1F1610),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Phụ trách: ${t.assignedMemberName ?? "Chưa phân công"} | Trạng thái: ${t.status}',
                          style: const TextStyle(
                              fontSize: 11, color: Color(0xFF6B5E55)),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      context.push('/events/${widget.eventId}/tasks');
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: primaryColor,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    child: const Text('Xem việc',
                        style: TextStyle(
                            fontSize: 11.5, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // Bảng Báo Cáo Quyết Toán Thu Chi Minh Bạch tức thời (Task #205)
  Widget _buildTransparentBudgetReport(EventBudgetSummaryModel budget) {
    final surplus = budget.estimatedBudget - budget.totalActualExpenseAmount;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEADBCE)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(4),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.analytics_outlined,
                      color: primaryColor, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Báo Cáo Quyết Toán Minh Bạch',
                    style: TextStyle(
                      fontFamily: 'Be Vietnam Pro',
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1F1610),
                    ),
                  ),
                ],
              ),
              IconButton(
                tooltip: 'In / Tải Báo Cáo Quyết Toán',
                icon: const Icon(Icons.print_outlined,
                    size: 18, color: primaryColor),
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Đang chuẩn bị bản in báo cáo quyết toán sự kiện...'),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 4 khối số liệu chủ chốt
          Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  'Tổng Dự Toán Phê Duyệt',
                  budget.formattedEstimated,
                  const Color(0xFF1F1610),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildMetricTile(
                  'Tổng Tạm Ứng Giải Ngân',
                  budget.formattedAdvance,
                  amberColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  'Tổng Thực Chi Đã Duyệt',
                  budget.formattedActual,
                  primaryColor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildMetricTile(
                  surplus >= 0 ? 'Thặng Dư Kết Chuyển' : 'Thâm Hụt Ngân Sách',
                  AppFormatters.formatVnd(surplus.abs().round()),
                  surplus >= 0 ? emeraldColor : dangerColor,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),
          const Divider(height: 1, color: Color(0xFFEADBCE)),
          const SizedBox(height: 12),

          // Danh sách phân rã theo hạng mục công việc
          if (budget.taskBreakdowns.isNotEmpty) ...[
            const Text(
              'Chi tiết quyết toán từng hạng mục công việc:',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1F1610),
              ),
            ),
            const SizedBox(height: 8),
            ...budget.taskBreakdowns.map((t) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        t.taskName,
                        style: const TextStyle(
                            fontSize: 12, color: Color(0xFF4B5563)),
                      ),
                    ),
                    Text(
                      'Thực chi: ${t.formattedActual}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1F1610),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildMetricTile(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF9F8F6),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE8E4DF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(fontSize: 11, color: Color(0xFF8A7A70))),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
