import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../event/data/models/event_models.dart';
import '../../../genealogy/data/models/branch_models.dart';
import '../../data/models/contributions_list_report_models.dart';
import '../../../../core/theme/app_theme.dart';

import '../../../../core/l10n/app_translator.dart';

class BranchFilterOption {
  final String branchId;
  final String label;

  const BranchFilterOption({required this.branchId, required this.label});
}

/// Thanh bộ lọc đa chiều cho Bảng kê công đức: Sự kiện, Chi/nhánh, Loại đóng góp, Khoảng ngày.
class ContributionsReportFilterBar extends StatelessWidget {
  final ContributionsReportFiltersModel filters;
  final List<EventModel> events;
  final List<BranchFilterOption> branches;
  final bool isBranchScoped;
  final String? managedBranchName;
  final ValueChanged<String?> onEventChanged;
  final ValueChanged<String?> onBranchChanged;
  final ValueChanged<ContributionReportTypeFilter> onTypeChanged;
  final VoidCallback onPickFromDate;
  final VoidCallback onPickToDate;
  final VoidCallback onClearFilters;

  const ContributionsReportFilterBar({
    super.key,
    required this.filters,
    required this.events,
    required this.branches,
    required this.isBranchScoped,
    this.managedBranchName,
    required this.onEventChanged,
    required this.onBranchChanged,
    required this.onTypeChanged,
    required this.onPickFromDate,
    required this.onPickToDate,
    required this.onClearFilters,
  });

  static List<BranchFilterOption> flattenBranches(BranchTreeNodeDto? root) {
    if (root == null) return const [];
    final options = <BranchFilterOption>[];
    void visit(BranchTreeNodeDto node, int depth) {
      final indent = depth > 0 ? '${'  ' * depth}↳ ' : '';
      options.add(
        BranchFilterOption(
          branchId: node.branchId,
          label: '$indent${node.branchName}',
        ),
      );
      for (final child in node.children) {
        visit(child, depth + 1);
      }
    }

    visit(root, 0);
    return options;
  }

  @override
  Widget build(BuildContext context) {
    final activeType = filters.typeFilter;
    final hasAnyClearable =
        filters.eventId != null ||
        filters.from != null ||
        filters.to != null ||
        filters.type != null ||
        (!isBranchScoped && filters.branchId != null);

    // Đảm bảo DropdownButton không lỗi nếu eventId chưa có trong events đã tải.
    final eventItems = <DropdownMenuItem<String?>>[
      DropdownMenuItem<String?>(
        value: null,
        child: Text(
          appTr('Tất cả sự kiện dòng họ'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      for (final e in events)
        DropdownMenuItem<String?>(
          value: e.eventId,
          child: Text(
            e.eventName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      if (filters.eventId != null &&
          !events.any((e) => e.eventId == filters.eventId))
        DropdownMenuItem<String?>(
          value: filters.eventId,
          child: Text(
            appTr('Sự kiện (${filters.eventId})'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
    ];

    final branchItems = <DropdownMenuItem<String?>>[
      DropdownMenuItem<String?>(
        value: null,
        child: Text(
          appTr('Tất cả chi / nhánh'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      for (final b in branches)
        DropdownMenuItem<String?>(
          value: b.branchId,
          child: Text(b.label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      if (filters.branchId != null &&
          !branches.any((b) => b.branchId == filters.branchId))
        DropdownMenuItem<String?>(
          value: filters.branchId,
          child: Text(
            'Chi (${filters.branchId})',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(6),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.filter_alt_outlined,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  appTr('Bộ Lọc Bảng Kê Công Đức'),
                  style: TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.ink,
                  ),
                ),
              ),
              if (hasAnyClearable)
                TextButton.icon(
                  onPressed: onClearFilters,
                  icon: const Icon(Icons.clear_all_rounded, size: 16),
                  label: Text(appTr('Xóa lọc'), style: TextStyle(fontSize: 12)),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 32),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),

          LayoutBuilder(
            builder: (context, constraints) {
              final twoCols = constraints.maxWidth >= 680;
              final eventField = _LabeledDropdownField<String?>(
                label: appTr('Kỳ lễ / Sự kiện'),
                value: filters.eventId,
                items: eventItems,
                onChanged: onEventChanged,
              );
              final branchField = isBranchScoped
                  ? _LockedBranchBadge(
                      branchLabel:
                          managedBranchName != null &&
                              managedBranchName!.trim().isNotEmpty
                          ? managedBranchName!
                          : appTr('Chi nhánh bạn quản lý'),
                    )
                  : _LabeledDropdownField<String?>(
                      label: appTr('Chi / Nhánh'),
                      value: filters.branchId,
                      items: branchItems,
                      onChanged: onBranchChanged,
                    );

              if (twoCols) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: eventField),
                    const SizedBox(width: 12),
                    Expanded(child: branchField),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [eventField, const SizedBox(height: 10), branchField],
              );
            },
          ),
          const SizedBox(height: 12),

          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              // Chọn loại đóng góp
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    appTr('Hình thức:'),
                    style: TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                  for (final option in ContributionReportTypeFilter.values)
                    ChoiceChip(
                      label: Text(
                        option.label,
                        style: TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 12,
                          fontWeight: activeType == option
                              ? FontWeight.bold
                              : FontWeight.w500,
                          color: activeType == option
                              ? Colors.white
                              : AppColors.inkSecondary,
                        ),
                      ),
                      selected: activeType == option,
                      selectedColor: AppColors.primary,
                      backgroundColor: AppColors.canvas,
                      side: BorderSide(
                        color: activeType == option
                            ? AppColors.primary
                            : AppColors.borderStrong,
                      ),
                      onSelected: (_) => onTypeChanged(option),
                    ),
                ],
              ),

              // Khoảng ngày Từ - Đến
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _DateFilterButton(
                    prefix: appTr('Từ:'),
                    date: filters.from,
                    onTap: onPickFromDate,
                  ),
                  _DateFilterButton(
                    prefix: appTr('Đến:'),
                    date: filters.to,
                    onTap: onPickToDate,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LabeledDropdownField<T> extends StatelessWidget {
  final String label;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  const _LabeledDropdownField({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(
          fontFamily: AppTypography.sans,
          fontSize: 12,
          color: AppColors.inkMuted,
        ),
        filled: true,
        fillColor: AppColors.canvas,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
          borderRadius: AppTheme.dropdownBorderRadius,
          dropdownColor: AppColors.surface,
          icon: AppTheme.dropdownIcon,
          isExpanded: true,
          value: value,
          items: items,
          onChanged: onChanged,
          style: const TextStyle(
            fontFamily: AppTypography.sans,
            fontSize: 12.5,
            color: AppColors.ink,
          ),
        ),
      ),
    );
  }
}

class _LockedBranchBadge extends StatelessWidget {
  final String branchLabel;

  const _LockedBranchBadge({required this.branchLabel});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: AppColors.goldSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFEAD49A)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.account_tree_outlined,
            size: 16,
            color: AppColors.goldText,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  appTr('Phạm vi Trưởng chi'),
                  style: TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 10.5,
                    color: AppColors.goldText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  branchLabel,
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.ink,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const Icon(Icons.lock_outline, size: 15, color: AppColors.goldText),
        ],
      ),
    );
  }
}

class _DateFilterButton extends StatelessWidget {
  final String prefix;
  final DateTime? date;
  final VoidCallback onTap;

  const _DateFilterButton({
    required this.prefix,
    required this.date,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final text = date != null
        ? '$prefix ${AppFormatters.formatDate(date!)}'
        : appTr('$prefix Chọn ngày');

    return OutlinedButton.icon(
      onPressed: onTap,
      icon: const Icon(Icons.calendar_today_outlined, size: 14),
      label: Text(
        text,
        style: const TextStyle(
          fontFamily: AppTypography.sans,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: date != null
            ? AppColors.primary
            : AppColors.inkSecondary,
        backgroundColor: date != null ? AppColors.dangerSoft : AppColors.canvas,
        side: BorderSide(
          color: date != null ? AppColors.primary : AppColors.borderStrong,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}
