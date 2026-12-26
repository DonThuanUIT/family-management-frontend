import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../data/models/event_transparency_report_models.dart';

import '../../../../core/l10n/app_translator.dart';

/// Thẻ Hero đầu trang Báo Cáo Thu Chi Minh Bạch Sau Sự Kiện.
class TransparencyHeroBanner extends StatelessWidget {
  final EventTransparencyReportModel report;

  const TransparencyHeroBanner({super.key, required this.report});

  @override
  Widget build(BuildContext context) {
    final isClosed = report.isEventClosed;
    final dateText = report.eventDatetime != null
        ? AppFormatters.formatDateTime(report.eventDatetime!)
        : null;
    final closedText = report.closedAt != null
        ? AppFormatters.formatDate(report.closedAt!)
        : null;

    return Container(
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withAlpha(42),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: isClosed
                      ? const Color(0xFFF5D061)
                      : const Color(0xFFFFF3CD),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isClosed
                          ? Icons.verified_rounded
                          : Icons.visibility_outlined,
                      size: 14,
                      color: const Color(0xFF4A2E00),
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        isClosed
                            ? (closedText != null
                                  ? appTr('Đã khóa sổ minh bạch • $closedText')
                                  : appTr('Đã khóa sổ minh bạch'))
                            : appTr('Báo cáo tạm tính • Chỉ đọc'),
                        style: const TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF4A2E00),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(32),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white.withAlpha(65)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.lock_outline, size: 12, color: Colors.white),
                    SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        appTr('Chế độ chỉ đọc'),
                        style: TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(30),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withAlpha(55)),
                ),
                child: const Icon(
                  Icons.temple_buddhist_outlined,
                  color: Color(0xFFF5D061),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      report.eventName,
                      style: const TextStyle(
                        fontFamily: AppTypography.serif,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      appTr(
                        'Quyết toán thu chi công khai dành cho toàn thể con cháu trong dòng họ',
                      ),
                      style: TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 12,
                        color: Colors.white.withAlpha(220),
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.black.withAlpha(42),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withAlpha(28)),
            ),
            child: Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                if (dateText != null)
                  _HeroMetaChip(icon: Icons.event_outlined, label: dateText),
                if (report.location != null &&
                    report.location!.trim().isNotEmpty)
                  _HeroMetaChip(
                    icon: Icons.location_on_outlined,
                    label: report.location!.trim(),
                  ),
                _HeroMetaChip(
                  icon: Icons.account_balance_wallet_outlined,
                  label: appTr(
                    'Dự toán: ${AppFormatters.formatVnd(report.estimatedBudget.round())}',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroMetaChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _HeroMetaChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: const Color(0xFFF5D061)),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: AppTypography.sans,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}
