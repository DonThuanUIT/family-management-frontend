import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

import '../../core/l10n/app_translator.dart';

/// Nhóm sắc thái ngữ nghĩa dùng chung cho huy hiệu trạng thái toàn hệ thống.
enum HeritageBadgeTone { primary, emerald, amber, danger, gold, neutral }

/// Nhãn trạng thái bo tròn chuẩn Di Sản & Gia Tộc.
class HeritageStatusBadge extends StatelessWidget {
  final String label;
  final HeritageBadgeTone tone;
  final IconData? icon;
  final bool useMono;

  const HeritageStatusBadge({
    super.key,
    required this.label,
    this.tone = HeritageBadgeTone.primary,
    this.icon,
    this.useMono = false,
  });

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border) = _paletteFor(tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(color: border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: useMono
                  ? AppTypography.mono(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: fg,
                    )
                  : TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: fg,
                    ),
            ),
          ),
        ],
      ),
    );
  }

  static (Color, Color, Color) _paletteFor(HeritageBadgeTone tone) {
    switch (tone) {
      case HeritageBadgeTone.primary:
        return (
          AppColors.primarySoft,
          AppColors.primary,
          AppColors.primary.withAlpha(56),
        );
      case HeritageBadgeTone.emerald:
        return (
          AppColors.emeraldSoft,
          AppColors.emerald,
          AppColors.emerald.withAlpha(60),
        );
      case HeritageBadgeTone.amber:
        return (
          AppColors.amberSoft,
          AppColors.amber,
          AppColors.amber.withAlpha(64),
        );
      case HeritageBadgeTone.danger:
        return (
          AppColors.dangerSoft,
          AppColors.danger,
          AppColors.danger.withAlpha(64),
        );
      case HeritageBadgeTone.gold:
        return (
          AppColors.goldSoft,
          AppColors.goldText,
          AppColors.gold.withAlpha(90),
        );
      case HeritageBadgeTone.neutral:
        return (
          AppColors.surfaceSubtle,
          AppColors.inkSecondary,
          AppColors.border,
        );
    }
  }
}

/// Thẻ hiển thị đời thứ trên cây phả hệ và hồ sơ thành viên ("Đời thứ X").
class HeritageGenerationChip extends StatelessWidget {
  final int generationLevel;
  final String? branchLabel;

  const HeritageGenerationChip({
    super.key,
    required this.generationLevel,
    this.branchLabel,
  });

  @override
  Widget build(BuildContext context) {
    final text = branchLabel == null || branchLabel!.trim().isEmpty
        ? appTr('Đời thứ $generationLevel')
        : appTr('Đời thứ $generationLevel • ${branchLabel!.trim()}');
    return HeritageStatusBadge(
      label: text,
      tone: HeritageBadgeTone.primary,
      icon: Icons.account_tree_outlined,
    );
  }
}
