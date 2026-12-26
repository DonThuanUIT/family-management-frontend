import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'heritage_card.dart';

import '../../core/l10n/app_translator.dart';

/// Thanh tìm kiếm & lọc gọn gàng một dòng (tự cuộn ngang trên màn hẹp).
class HeritageFilterBar extends StatelessWidget {
  final TextEditingController? searchController;
  final String searchHint;
  final ValueChanged<String>? onSearchChanged;
  final List<Widget> filters;
  final bool wrapFilters;

  const HeritageFilterBar({
    super.key,
    this.searchController,
    this.searchHint = 'Tìm kiếm...',
    this.onSearchChanged,
    this.filters = const [],
    this.wrapFilters = false,
  });

  @override
  Widget build(BuildContext context) {
    final isWide =
        MediaQuery.sizeOf(context).width >= (wrapFilters ? 1370 : 760);

    final searchField = searchController == null && onSearchChanged == null
        ? null
        : TextField(
            controller: searchController,
            onChanged: onSearchChanged,
            decoration: InputDecoration(
              hintText: appTr(searchHint),
              prefixIcon: const Icon(
                Icons.search,
                size: 19,
                color: AppColors.inkMuted,
              ),
              filled: true,
              fillColor: AppColors.surfaceSubtle,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.5,
                ),
              ),
            ),
          );

    final filterStrip = filters.isEmpty
        ? null
        : wrapFilters && !isWide
        ? Wrap(spacing: 8, runSpacing: 6, children: filters)
        : SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (int i = 0; i < filters.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  filters[i],
                ],
              ],
            ),
          );

    return HeritageCard(
      padding: const EdgeInsets.all(12),
      child: isWide && searchField != null && filterStrip != null
          ? Row(
              children: [
                Expanded(child: searchField),
                const SizedBox(width: 12),
                filterStrip,
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                ?searchField,
                if (searchField != null && filterStrip != null)
                  const SizedBox(height: 10),
                ?filterStrip,
              ],
            ),
    );
  }
}
