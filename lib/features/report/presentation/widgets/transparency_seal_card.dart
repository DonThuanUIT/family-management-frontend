import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../data/models/event_transparency_report_models.dart';

import '../../../../core/l10n/app_translator.dart';

/// Khối Niêm Phong & Minh Bạch Sổ Sách (lấy cảm hứng từ Figma Screen 06).
class TransparencySealCard extends StatelessWidget {
  final EventTransparencyReportModel report;

  const TransparencySealCard({super.key, required this.report});

  @override
  Widget build(BuildContext context) {
    final isClosed = report.isEventClosed;
    final generatedText = report.generatedAt != null
        ? AppFormatters.formatDateTime(report.generatedAt!)
        : AppFormatters.formatDateTime(DateTime.now());

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.cardShadow,
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.verified_user_outlined,
                size: 18,
                color: AppColors.primary,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  appTr('Xác Thực & Minh Bạch Số Liệu'),
                  style: TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final stackVertical = constraints.maxWidth < 310;
              final leftBox = _SealTile(
                caption: appTr('TRẠNG THÁI SỔ SÁCH'),
                icon: isClosed ? Icons.lock_rounded : Icons.menu_book_outlined,
                iconBg: isClosed
                    ? const Color(0xFFFDECEC)
                    : const Color(0xFFFEF7EC),
                iconColor: isClosed
                    ? const Color(0xFF8B1E1E)
                    : const Color(0xFFB45309),
                value: isClosed
                    ? appTr('Đã khóa sổ minh bạch')
                    : appTr('Sổ theo dõi công khai'),
                badgeText: report.eventStatusDisplayName,
                badgeColor: isClosed
                    ? const Color(0xFF8B1E1E)
                    : const Color(0xFF2E8B43),
              );
              final rightBox = _SealTile(
                caption: appTr('BẢO TOÀN DỮ LIỆU'),
                icon: Icons.fact_check_outlined,
                iconBg: const Color(0xFFEAF7EE),
                iconColor: const Color(0xFF2E8B43),
                value: appTr('Chế độ chỉ đọc'),
                badgeText: appTr('Cập nhật: $generatedText'),
                badgeColor: const Color(0xFF2E8B43),
              );

              if (stackVertical) {
                return Column(
                  children: [leftBox, const SizedBox(height: 10), rightBox],
                );
              }
              return Row(
                children: [
                  Expanded(child: leftBox),
                  const SizedBox(width: 10),
                  Expanded(child: rightBox),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: const Color(0xFFFAF8F5),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFEDE6DE)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 15,
                  color: Color(0xFF6B584E),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    appTr(
                      'Số liệu được hệ thống tổng hợp tự động từ sổ đóng góp và các chứng từ quyết toán đã đối soát. Con cháu xem trực tiếp theo chế độ chỉ đọc và có thể tải hoặc in bản báo cáo đối chiếu.',
                    ),
                    style: TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 11.5,
                      color: Color(0xFF5C4A42),
                      height: 1.4,
                    ),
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

class _SealTile extends StatelessWidget {
  final String caption;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String value;
  final String badgeText;
  final Color badgeColor;

  const _SealTile({
    required this.caption,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.value,
    required this.badgeText,
    required this.badgeColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF8F5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE8DFD8)),
      ),
      child: Column(
        children: [
          Text(
            caption,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppTypography.sans,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
              color: Color(0xFF7A6A60),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppTypography.sans,
              fontSize: 12.5,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1F1610),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            badgeText,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppTypography.sans,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: badgeColor,
            ),
          ),
        ],
      ),
    );
  }
}
