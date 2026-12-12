import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Thẻ nội dung chuẩn "Sơn Mài & Hoàng Kim": nền trắng ngà sạch, viền 1px mảnh,
/// bóng đổ ấm nhẹ và hỗ trợ viền nhấn trên/trái khi cần.
class HeritageCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color? topAccentColor;
  final Color? leftAccentColor;
  final double borderRadius;
  final VoidCallback? onTap;

  const HeritageCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.backgroundColor,
    this.borderColor,
    this.topAccentColor,
    this.leftAccentColor,
    this.borderRadius = AppRadius.lg,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    final hasAccent = topAccentColor != null || leftAccentColor != null;

    Widget content = Padding(padding: padding, child: child);
    if (hasAccent) {
      content = DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: topAccentColor != null
                ? BorderSide(color: topAccentColor!, width: 3.5)
                : BorderSide.none,
            left: leftAccentColor != null
                ? BorderSide(color: leftAccentColor!, width: 4)
                : BorderSide.none,
          ),
        ),
        child: content,
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: backgroundColor ?? AppColors.surface.withValues(alpha: 0.78),
        borderRadius: radius,
        border: Border.all(color: borderColor ?? AppColors.border, width: 1),
        boxShadow: AppShadows.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? content
          : Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                borderRadius: radius,
                child: content,
              ),
            ),
    );
  }
}

/// Thẻ KPI thống kê chuẩn dùng cho Ngân sách, Sổ cái, Hậu cần và Báo cáo.
class HeritageKpiCard extends StatelessWidget {
  final String label;
  final String value;
  final String? subtitle;
  final IconData icon;
  final Color accentColor;
  final bool useMonoValue;
  final VoidCallback? onTap;

  const HeritageKpiCard({
    super.key,
    required this.label,
    required this.value,
    this.subtitle,
    required this.icon,
    this.accentColor = AppColors.primary,
    this.useMonoValue = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return HeritageCard(
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                    color: AppColors.inkMuted,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 17, color: accentColor),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: useMonoValue
                ? AppTypography.mono(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  )
                : const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
          ),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              subtitle!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: AppTypography.sans,
                fontSize: 12,
                height: 1.4,
                color: AppColors.inkSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
