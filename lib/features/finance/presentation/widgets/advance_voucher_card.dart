import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/security/rbac_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../data/models/advance_voucher_models.dart';
import '../../data/models/settlement_models.dart';
import '../providers/settlement_providers.dart';
import 'confirm_disbursement_dialog.dart';
import 'submit_settlement_dialog.dart';

import '../../../../core/l10n/app_translator.dart';

/// Thẻ hiển thị một phiếu tạm ứng sự kiện (US-46).
/// Tích hợp nút "Xác nhận đã giải ngân" dành riêng cho Thủ quỹ sự kiện.
class AdvanceVoucherCard extends ConsumerWidget {
  final AdvanceVoucherModel voucher;
  final bool isClosed;
  final List<dynamic>? personnel;
  final String? eventId;
  final VoidCallback? onDisbursed;

  const AdvanceVoucherCard({
    super.key,
    required this.voucher,
    this.isClosed = false,
    this.personnel,
    this.eventId,
    this.onDisbursed,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(dualRbacSessionProvider);
    final isSelfAdvance =
        session.memberId.isNotEmpty &&
        session.memberId == voucher.recipientMemberId;
    final hasTreasurerPermission = session.canDisburseAdvanceVoucher(
      isClosed: isClosed,
      personnel: personnel,
      eventId: eventId,
    );
    final canDisburse = hasTreasurerPermission && !isSelfAdvance;
    final canSubmitSettlement =
        !isClosed &&
        (session.isAdmin ||
            session.isClanHead ||
            isSelfAdvance ||
            session.canCreateAdvanceVoucher(
              isClosed: isClosed,
              personnel: personnel,
              eventId: eventId,
            ));
    final settlement = voucher.status == AdvanceVoucherStatusEnum.pendingReview
        ? ref.watch(settlementByAdvanceProvider(voucher.advanceVoucherId)).value
        : null;
    final isNeedsExplanation =
        settlement?.settlementStatus ==
        ExpenseSettlementStatusEnum.needsExplanation;

    final status = voucher.status;
    final recipientName =
        voucher.recipientMemberName ?? voucher.recipientMemberId;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: status.badgeBorderColor.withAlpha(100)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(5),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Header: Mã phiếu + Huy hiệu trạng thái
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
                    size: 15,
                    color: AppColors.inkMuted,
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      voucher.advanceVoucherId,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.mono(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: status.badgeBackgroundColor,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: status.badgeBorderColor,
                    width: 0.8,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(status.icon, size: 12, color: status.badgeTextColor),
                    const SizedBox(width: 4),
                    Text(
                      status.displayName,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        color: status.badgeTextColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // 2. Số tiền tạm ứng
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                appTr('Số tiền tạm ứng:'),
                style: TextStyle(fontSize: 12, color: AppColors.inkSecondary),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  voucher.formattedAdvanceAmount,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.mono(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.tealLedger,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),

          // 3. Người nhận
          Row(
            children: [
              const Icon(
                Icons.person_pin_outlined,
                size: 14,
                color: AppColors.inkMuted,
              ),
              const SizedBox(width: 5),
              Text(
                appTr('Người nhận: '),
                style: TextStyle(fontSize: 11.5, color: AppColors.inkSecondary),
              ),
              Expanded(
                child: Text(
                  recipientName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),

          // 4. Hạn nộp chứng từ
          Row(
            children: [
              const Icon(
                Icons.event_available_outlined,
                size: 14,
                color: AppColors.inkMuted,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  appTr(
                    'Hạn nộp chứng từ: ${voucher.formattedSettlementDeadline}',
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ),
            ],
          ),

          // 5. Ghi chú giao tiền nếu có
          if (voucher.disbursementNotes != null &&
              voucher.disbursementNotes!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFF9F8F6),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE8E4DF)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    size: 13,
                    color: Color(0xFF047857),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      appTr('Giao tiền: ${voucher.disbursementNotes!}'),
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: Color(0xFF4B5563),
                        height: 1.25,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // 6. Action: Nút giải ngân dành riêng cho Thủ quỹ
          if (voucher.isPendingDisbursement) ...[
            const SizedBox(height: 10),
            if (canDisburse)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    final res = await ConfirmDisbursementDialog.show(
                      context,
                      voucher: voucher,
                    );
                    if (res != null) {
                      onDisbursed?.call();
                    }
                  },
                  icon: const Icon(Icons.paid_outlined, size: 15),
                  label: Text(
                    appTr('Xác nhận đã chi tiền'),
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.tealLedger,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              )
            else
              Row(
                children: [
                  const Icon(
                    Icons.hourglass_empty,
                    size: 13,
                    color: AppColors.amber,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      hasTreasurerPermission && isSelfAdvance
                          ? appTr(
                              'Không thể tự xác nhận giải ngân cho khoản tạm ứng của chính mình (cần Thủ quỹ khác / Trưởng tộc xác nhận).',
                            )
                          : appTr('Đang chờ Thủ quỹ xác nhận giao tiền...'),
                      style: const TextStyle(
                        fontSize: 11,
                        fontStyle: FontStyle.italic,
                        color: AppColors.amber,
                      ),
                    ),
                  ),
                ],
              ),
          ],

          // 7. Action: Nộp quyết toán thực chi (US-54) dành cho khoản đã giải ngân / quá hạn
          if (canSubmitSettlement &&
              (voucher.status == AdvanceVoucherStatusEnum.unsettled ||
                  voucher.status == AdvanceVoucherStatusEnum.overdue)) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () async {
                  final ok = await SubmitSettlementDialog.show(
                    context,
                    voucher: voucher,
                  );
                  if (ok == true) {
                    ref.invalidate(
                      settlementByAdvanceProvider(voucher.advanceVoucherId),
                    );
                    onDisbursed?.call();
                  }
                },
                icon: const Icon(Icons.receipt_long_rounded, size: 15),
                label: Text(
                  appTr('Nộp Quyết Toán Thực Chi & Hóa Đơn'),
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ],

          // 8. Trạng thái Chờ đối soát / Cần giải trình (bị từ chối)
          if (voucher.status == AdvanceVoucherStatusEnum.pendingReview) ...[
            const SizedBox(height: 10),
            if (isNeedsExplanation) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFDAD6),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.danger, width: 0.9),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      size: 15,
                      color: AppColors.danger,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        (settlement?.rejectionReason != null &&
                                settlement!.rejectionReason!.trim().isNotEmpty)
                            ? appTr(
                                'Chứng từ bị từ chối: ${settlement.rejectionReason!.trim()}',
                              )
                            : appTr(
                                'Chứng từ bị từ chối — Vui lòng gửi lại minh chứng hợp lệ.',
                              ),
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.danger,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (canSubmitSettlement) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final ok = await SubmitSettlementDialog.show(
                        context,
                        voucher: voucher,
                        initialSettlement: settlement,
                      );
                      if (ok == true) {
                        ref.invalidate(
                          settlementByAdvanceProvider(voucher.advanceVoucherId),
                        );
                        onDisbursed?.call();
                      }
                    },
                    icon: const Icon(Icons.upload_file_outlined, size: 15),
                    label: Text(
                      appTr('Gửi Lại Chứng Từ Quyết Toán'),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ],
            ] else
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF9C3),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: const Color(0xFFEAB308),
                    width: 0.8,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.hourglass_top_rounded,
                      size: 14,
                      color: Color(0xFF854D0E),
                    ),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        appTr(
                          'Đã nộp hồ sơ quyết toán — Đang chờ Thủ quỹ đối soát chứng từ.',
                        ),
                        style: TextStyle(
                          fontSize: 11,
                          color: Color(0xFF854D0E),
                          fontWeight: FontWeight.w600,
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
}
