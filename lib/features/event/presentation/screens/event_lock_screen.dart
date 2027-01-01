import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/security/rbac_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/error_message_box.dart';
import '../../../../core/widgets/heritage_shell_scope.dart';
import '../../../finance/data/models/ledger_adjustment_models.dart';
import '../../data/models/event_budget_models.dart';
import '../../data/models/event_lock_precheck_models.dart';
import '../providers/event_lock_providers.dart';
import '../providers/event_providers.dart';

import '../../../../core/l10n/app_translator.dart';

/// Màn hình Thẩm Định Điều Kiện & Khóa Sổ Sự Kiện (Task #202, #205, #208 - US-57, US-13, US-58).
class EventLockScreen extends ConsumerStatefulWidget {
  final String eventId;

  const EventLockScreen({super.key, required this.eventId});

  @override
  ConsumerState<EventLockScreen> createState() => _EventLockScreenState();
}

class _EventLockScreenState extends ConsumerState<EventLockScreen> {
  static const Color primaryColor = AppColors.primary; // Đỏ huyết dụ
  static const Color backgroundColor = AppColors.canvas; // Trắng ngà
  static const Color dangerColor = AppColors.danger; // Đỏ chặn
  static const Color emeraldColor = AppColors.tealLedger; // Xanh lục đạt
  static const Color amberColor = AppColors.amber;

  bool _isClosing = false;
  bool _justClosed = false;

  Future<void> _handleCloseEvent() async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.lock_rounded, color: primaryColor, size: 24),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                appTr('Xác Nhận Khóa Sổ Sự Kiện'),
                style: TextStyle(
                  fontFamily: AppTypography.sans,
                  fontSize: 16.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              appTr('⚠️ LƯU Ý BẢO MẬT & BẤT BIẾN:'),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: primaryColor,
              ),
            ),
            SizedBox(height: 8),
            Text(
              appTr(
                    '1. Sau khi khóa sổ, toàn bộ quyền thêm, sửa, xóa các khoản thu chi, tạm ứng và phân công của sự kiện sẽ chuyển vĩnh viễn sang trạng thái CHỈ ĐỌC (chỉ xem).\n',
                  ) +
                  appTr(
                    '2. Hệ thống sẽ tự động chốt số liệu và phát sinh bản ghi CHUYỂN TIỀN DƯ VỀ QUỸ CHUNG vào Quỹ Chung của Dòng họ trên Sổ Cái Bất Biến (IMMUTABLE_LEDGER).\n\n',
                  ) +
                  appTr('Bạn có chắc chắn muốn tiến hành khóa sổ sự kiện này?'),
              style: TextStyle(
                fontSize: 12.5,
                height: 1.45,
                color: Color(0xFF1F1610),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(appTr('Xem lại')),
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
            child: Text(
              appTr('Xác Nhận Khóa Sổ'),
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isClosing = true);

    try {
      final controller = ref.read(eventLockControllerProvider);
      await controller.closeEvent(widget.eventId);

      if (mounted) {
        setState(() {
          _justClosed = true;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: emeraldColor,
            duration: Duration(seconds: 4),
            content: Row(
              children: [
                Icon(Icons.check_circle_outline, color: Colors.white, size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    appTr('Khóa sổ sự kiện thành công.'),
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
        ref.invalidate(eventLockPrecheckProvider(widget.eventId));
        showErrorMessageBox(
          context: context,
          error: e,
          title: appTr('Khóa sổ sự kiện thất bại'),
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
    final isInsideShell = HeritageShellScope.isInside(context);

    final subtitleText = precheckAsync.when(
      data: (p) => p.eventName,
      loading: () => appTr('Đang quét điều kiện...'),
      error: (_, _) => appTr('Sự kiện ID: ${widget.eventId}'),
    );

    final refreshBtn = IconButton(
      tooltip: appTr('Quét lại điều kiện'),
      icon: const Icon(Icons.refresh, size: 20, color: AppColors.inkSecondary),
      onPressed: () {
        ref.invalidate(eventLockPrecheckProvider(widget.eventId));
        ref.invalidate(eventBudgetSummaryProvider(widget.eventId));
      },
    );

    final inlineShellHeader = Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
                  appTr('Kiểm tra & khóa sổ sự kiện'),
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
                  subtitleText,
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
          refreshBtn,
        ],
      ),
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
                    appTr('Kiểm tra & khóa sổ sự kiện'),
                    style: TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.ink,
                    ),
                  ),
                  Text(
                    subtitleText,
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
              actions: [refreshBtn, const SizedBox(width: 4)],
            ),
      body: precheckAsync.when(
        loading: () => Column(
          children: [
            if (isInsideShell)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: inlineShellHeader,
              ),
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: primaryColor,
                    ),
                    SizedBox(height: 12),
                    Text(
                      appTr(
                        'Hệ thống đang quét toàn diện điều kiện khóa sổ sự kiện...',
                      ),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        error: (err, st) => Column(
          children: [
            if (isInsideShell)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: inlineShellHeader,
              ),
            Expanded(
              child: Center(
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
                        appTr('Không thể kiểm tra điều kiện khóa sổ sự kiện'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        formatErrorMessage(err),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () {
                          ref.invalidate(
                            eventLockPrecheckProvider(widget.eventId),
                          );
                        },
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
            ),
          ],
        ),
        data: (precheck) {
          final session = ref.watch(dualRbacSessionProvider);
          final eventDetail = ref
              .watch(eventDetailsProvider(widget.eventId))
              .asData
              ?.value;
          final hasClosePermission = session.canCloseEvent(
            personnel: eventDetail?.personnel,
            eventId: widget.eventId,
          );
          final isAlreadyClosed =
              precheck.status.toLowerCase() == 'closed' || _justClosed;
          final hasEnded = precheck.status.toLowerCase() == 'ended';
          final canClose = precheck.canClose && hasEnded;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 840),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (isInsideShell) ...[
                      inlineShellHeader,
                      const SizedBox(height: 16),
                    ],
                    // 1. Thẻ Trạng Thái Khóa Sổ / Banner Thành Công Thặng Dư (Task #208 - US-58)
                    if (isAlreadyClosed)
                      ref
                          .watch(eventSurplusTransferProvider(widget.eventId))
                          .when(
                            data: (transfer) =>
                                _buildClosedSuccessCard(transfer),
                            loading: () => _buildClosedSimpleBanner(
                              appTr('Đang tải giao dịch kết chuyển.'),
                            ),
                            error: (_, _) => _buildClosedSimpleBanner(
                              appTr('Không thể tải giao dịch kết chuyển.'),
                              onRetry: () => ref.invalidate(
                                eventSurplusTransferProvider(widget.eventId),
                              ),
                            ),
                          )
                    else
                      _buildPrecheckStatusBanner(precheck, hasEnded),

                    const SizedBox(height: 20),

                    // 2. Checklist 3 Điều Kiện Tiền Thẩm Định (Task #202 - US-57)
                    Text(
                      appTr('Checklist Kiểm tra Điều Kiện Khóa Sổ'),
                      style: TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1F1610),
                      ),
                    ),
                    const SizedBox(height: 10),

                    if (!isAlreadyClosed) ...[
                      _buildChecklistCriterion(
                        title: appTr(
                          'Sự kiện đã chuyển sang trạng thái Đã kết thúc',
                        ),
                        subtitle: hasEnded
                            ? appTr('Vòng đời sự kiện đã sẵn sàng để khóa sổ.')
                            : appTr(
                                'Vào danh sách sự kiện và chọn Chuyển Bước cho đến khi sự kiện ở trạng thái Đã kết thúc.',
                              ),
                        isPassed: hasEnded,
                        blockingCount: hasEnded ? 0 : 1,
                      ),
                      const SizedBox(height: 12),
                    ],

                    // Điều kiện 1: Toàn bộ chứng từ chi hợp lệ (0 khoản NeedsExplanation)
                    _buildChecklistCriterion(
                      title: appTr(
                        '1. Không còn chứng từ chi bị từ chối / cần giải trình',
                      ),
                      subtitle: appTr(
                        'Tất cả chứng từ chi tiêu thực tế đã được thủ quỹ kiểm tra hợp lệ.',
                      ),
                      isPassed: precheck.needsExplanationCount == 0,
                      blockingCount: precheck.needsExplanationCount,
                      blockingDetailsWidget: precheck.needsExplanationCount > 0
                          ? _buildNeedsExplanationList(
                              precheck.needsExplanationVouchers,
                            )
                          : null,
                    ),

                    const SizedBox(height: 12),

                    // Điều kiện 2: Toàn bộ phiếu tạm ứng đã được tất toán (0 phiếu chưa tất toán)
                    _buildChecklistCriterion(
                      title: appTr(
                        '2. Toàn bộ phiếu tạm ứng đã tất toán hoàn tất',
                      ),
                      subtitle: appTr(
                        'Không còn khoản tạm ứng nào đang lưu động chưa nộp chứng từ hoặc chưa hoàn ứng.',
                      ),
                      isPassed: precheck.unsettledAdvanceCount == 0,
                      blockingCount: precheck.unsettledAdvanceCount,
                      blockingDetailsWidget: precheck.unsettledAdvanceCount > 0
                          ? _buildUnsettledAdvancesList(
                              precheck.unsettledAdvanceVouchers,
                            )
                          : null,
                    ),

                    const SizedBox(height: 12),

                    // Điều kiện 3: Toàn bộ công việc sự kiện đã hoàn thành (0 task chưa xong)
                    _buildChecklistCriterion(
                      title: appTr(
                        '3. Toàn bộ công việc tổ chức sự kiện đã hoàn thành',
                      ),
                      subtitle: appTr(
                        'Tất cả hạng mục hậu cần, lễ tế, khánh tiết đã chuyển trạng thái Hoàn thành.',
                      ),
                      isPassed: precheck.uncompletedTaskCount == 0,
                      blockingCount: precheck.uncompletedTaskCount,
                      blockingDetailsWidget: precheck.uncompletedTaskCount > 0
                          ? _buildUncompletedTasksList(
                              precheck.uncompletedTasks,
                            )
                          : null,
                    ),

                    const SizedBox(height: 24),

                    // 3. Nút Khóa Sổ Sự Kiện (Task #205 - US-13, S4-03)
                    if (!isAlreadyClosed) ...[
                      if (!hasClosePermission)
                        Container(
                          key: const Key('event_lock_readonly_notice'),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceSubtle,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.borderStrong),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.visibility_outlined,
                                color: AppColors.inkSecondary,
                                size: 22,
                              ),
                              SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      appTr(
                                        'Chế độ chỉ xem checklist kiểm tra',
                                      ),
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.ink,
                                      ),
                                    ),
                                    SizedBox(height: 3),
                                    Text(
                                      appTr(
                                        'Chỉ Thủ quỹ sự kiện, Trưởng tộc hoặc Quản trị hệ thống mới có quyền thực hiện khóa sổ sự kiện qua /close.',
                                      ),
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.inkSecondary,
                                        height: 1.4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        )
                      else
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
                                    canClose
                                        ? Icons.lock_open_rounded
                                        : Icons.lock_clock_rounded,
                                    color: canClose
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
                                          canClose
                                              ? appTr(
                                                  'Sẵn sàng khóa sổ sự kiện',
                                                )
                                              : appTr(
                                                  'Chưa đủ điều kiện khóa sổ sự kiện',
                                                ),
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: canClose
                                                ? emeraldColor
                                                : dangerColor,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          canClose
                                              ? appTr(
                                                  'Tất cả các điều kiện đều đã thỏa mãn. Thủ quỹ sự kiện hoặc Trưởng tộc có thể bấm khóa sổ.',
                                                )
                                              : appTr(
                                                  'Vui lòng xử lý toàn bộ các điểm nghẽn màu đỏ phía trên để kích hoạt quyền khóa sổ.',
                                                ),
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
                                  key: const Key('event_lock_close_button'),
                                  onPressed: canClose && !_isClosing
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
                                      : const Icon(
                                          Icons.lock_rounded,
                                          size: 18,
                                        ),
                                  label: Text(
                                    _isClosing
                                        ? appTr(
                                            'Đang khóa sổ và kết chuyển tiền còn dư...',
                                          )
                                        : appTr(
                                            'Khóa Sổ Sự Kiện (chuyển sang chỉ xem)',
                                          ),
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
                                      vertical: 14,
                                    ),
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
                      error: (_, _) => OutlinedButton(
                        onPressed: () => ref.invalidate(
                          eventBudgetSummaryProvider(widget.eventId),
                        ),
                        child: Text(
                          appTr('Không thể tải báo cáo quyết toán. Thử lại'),
                        ),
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

  // Banner tiền thẩm định
  Widget _buildPrecheckStatusBanner(
    EventLockPrecheckModel precheck,
    bool hasEnded,
  ) {
    final canClose = precheck.canClose && hasEnded;
    final blockingCount = precheck.totalBlockingCount + (hasEnded ? 0 : 1);
    final summary = !hasEnded && precheck.canClose
        ? appTr('Sự kiện phải ở trạng thái Đã kết thúc trước khi khóa sổ.')
        : precheck.summaryMessage;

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
                      ? appTr('ĐỦ ĐIỀU KIỆN KHÓA SỔ SỰ KIỆN')
                      : appTr(
                          'CHƯA THỂ KHÓA SỔ — CÒN $blockingCount ĐIỂM NGHẼN CẦN GIẢI QUYẾT',
                        ),
                  style: TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: canClose ? emeraldColor : dangerColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  summary.isNotEmpty
                      ? summary
                      : (canClose
                            ? appTr(
                                'Mọi công việc, chứng từ chi tiêu và tạm ứng đều đã hoàn tất đối soát.',
                              )
                            : appTr(
                                'Hệ thống đã phát hiện các điểm nghẽn chặn khóa sổ theo quy định minh bạch tài chính gia tộc.',
                              )),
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

  Widget _buildClosedSuccessCard(LedgerHistoryItemModel? transfer) {
    if (transfer == null) {
      return _buildClosedSimpleBanner(
        appTr('Không có giao dịch kết chuyển tiền còn dư.'),
      );
    }

    final amount = AppFormatters.formatVnd(transfer.amount.round());
    final balance = AppFormatters.formatVnd(transfer.runningBalance.round());
    return Card(
      color: const Color(0xFFDCFCE7),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              appTr('Đã kết chuyển tiền còn dư vào Quỹ chung'),
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(appTr('Số tiền kết chuyển: $amount')),
            Text(appTr('Số dư Quỹ chung sau kết chuyển: $balance')),
            TextButton.icon(
              onPressed: () {
                final id = Uri.encodeComponent(transfer.transactionId);
                context.push('/finance/ledger?transactionId=$id');
              },
              icon: const Icon(Icons.menu_book_outlined),
              label: Text(appTr('Xem giao dịch trên Sổ cái')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildClosedSimpleBanner(String message, {VoidCallback? onRetry}) {
    return Card(
      color: const Color(0xFFDCFCE7),
      child: ListTile(
        leading: const Icon(Icons.verified_rounded, color: emeraldColor),
        title: Text(appTr('Sự kiện đã được khóa sổ')),
        subtitle: Text(message),
        trailing: onRetry == null
            ? null
            : TextButton(onPressed: onRetry, child: Text(appTr('Thử lại'))),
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
                          fontSize: 11,
                          color: Color(0xFF6B5E55),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isPassed
                        ? const Color(0xFFDCFCE7)
                        : const Color(0xFFFFDAD6),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    isPassed ? appTr('ĐẠT') : appTr('CHẶN ($blockingCount)'),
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
  Widget _buildNeedsExplanationList(List<PendingSettlementItemModel> vouchers) {
    return Container(
      color: const Color(0xFFFFF9F9),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            appTr('Danh sách khoản chi bị từ chối / yêu cầu giải trình:'),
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
                  const Icon(
                    Icons.report_problem_outlined,
                    size: 16,
                    color: dangerColor,
                  ),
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
                          appTr(
                            'Người nhận: ${v.recipientMemberName} | Thực chi: ${v.formattedActualExpense}',
                          ),
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF6B5E55),
                          ),
                        ),
                        if (v.rejectionReason.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            appTr('Lý do từ chối: "${v.rejectionReason}"'),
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
                    child: Text(
                      appTr('Xử lý ngay'),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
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
          Text(
            appTr('Danh sách phiếu tạm ứng chưa hoàn tất tất toán:'),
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
                          appTr(
                            'Người nhận: ${a.recipientMemberName} | Tạm ứng: ${a.formattedAdvanceAmount}',
                          ),
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF6B5E55),
                          ),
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
                    child: Text(
                      appTr('Đối soát ngay'),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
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
          Text(
            appTr('Danh sách công việc chưa hoàn thành:'),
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
                  const Icon(
                    Icons.assignment_late_outlined,
                    size: 16,
                    color: dangerColor,
                  ),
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
                          appTr(
                            'Phụ trách: ${t.assignedMemberName ?? "Chưa phân công"} | Trạng thái: ${_formatTaskStatusLabel(t.status)}',
                          ),
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF6B5E55),
                          ),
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
                    child: Text(
                      appTr('Xem việc'),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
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
    final surplus = budget.estimatedBudget - budget.verifiedActualExpenseAmount;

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
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(
                      Icons.analytics_outlined,
                      color: primaryColor,
                      size: 20,
                    ),
                    SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        appTr('Báo Cáo Quyết Toán Minh Bạch'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 14.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: appTr('Mở & In Báo Cáo Thu Chi Minh Bạch'),
                icon: const Icon(
                  Icons.print_outlined,
                  size: 18,
                  color: primaryColor,
                ),
                onPressed: () {
                  context.push('/events/${widget.eventId}/transparency-report');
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
                  appTr('Tổng Dự Toán Phê Duyệt'),
                  budget.formattedEstimated,
                  const Color(0xFF1F1610),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildMetricTile(
                  appTr('Tổng tiền đã tạm ứng'),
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
                  appTr('Tổng Thực Chi Đã Duyệt'),
                  AppFormatters.formatVnd(
                    budget.verifiedActualExpenseAmount.round(),
                  ),
                  primaryColor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildMetricTile(
                  surplus >= 0
                      ? appTr('Thặng Dư Kết Chuyển')
                      : appTr('Thâm Hụt Ngân Sách'),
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
            Text(
              appTr('Chi tiết quyết toán từng hạng mục công việc:'),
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
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      appTr('Thực chi: ${t.formattedActual}'),
                      style: AppTypography.mono(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.ink,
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

  String _formatTaskStatusLabel(String status) {
    switch (status.trim()) {
      case 'Pending':
      case 'Todo':
      case 'NotStarted':
      case 'Assigned':
        return appTr('Chưa bắt đầu');
      case 'Accepted':
      case 'InProgress':
        return appTr('Đang thực hiện');
      case 'Completed':
      case 'Done':
        return appTr('Hoàn thành');
      case 'Rejected':
        return appTr('Từ chối');
      case 'Overdue':
        return appTr('Quá hạn');
      default:
        return appTr(status);
    }
  }

  Widget _buildMetricTile(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: AppColors.inkMuted),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: AppTypography.mono(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
