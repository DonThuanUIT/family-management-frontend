import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Tiêu đề đầu trang chuẩn Editorial Heritage: tiêu đề serif Merriweather,
/// mô tả ngắn, dải huy hiệu và cụm nút thao tác tự xuống dòng an toàn.
class HeritagePageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> badges;
  final List<Widget> actions;

  const HeritagePageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.badges = const [],
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 760;

    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (badges.isNotEmpty) ...[
          Wrap(spacing: 8, runSpacing: 6, children: badges),
          const SizedBox(height: 8),
        ],
        Text(
          title,
          style: const TextStyle(
            fontFamily: AppTypography.serif,
            fontSize: 22,
            fontWeight: FontWeight.w700,
            height: 1.35,
            color: AppColors.ink,
          ),
        ),
        if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            subtitle!,
            style: const TextStyle(
              fontFamily: AppTypography.sans,
              fontSize: 13.5,
              height: 1.5,
              color: AppColors.inkSecondary,
            ),
          ),
        ],
      ],
    );

    if (actions.isEmpty) {
      return titleBlock;
    }

    if (isWide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(child: titleBlock),
          const SizedBox(width: 16),
          Wrap(spacing: 8, runSpacing: 8, children: actions),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        titleBlock,
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: actions),
      ],
    );
  }
}
