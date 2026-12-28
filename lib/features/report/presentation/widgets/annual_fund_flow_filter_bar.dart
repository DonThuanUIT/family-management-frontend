import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

import '../../data/models/annual_fund_flow_report_models.dart';
import '../../../../core/theme/app_theme.dart';

import '../../../../core/l10n/app_translator.dart';

/// Thanh bộ lọc khoảng năm tài chính cho Báo cáo Sức khỏe Tài chính Dòng họ (US-71).
class AnnualFundFlowFilterBar extends StatelessWidget {
  final AnnualFundFlowFiltersModel filters;
  final ValueChanged<int?> onFromYearChanged;
  final ValueChanged<int?> onToYearChanged;
  final ValueChanged<AnnualFundFlowFiltersModel> onPresetSelected;
  final VoidCallback onClearFilters;

  const AnnualFundFlowFilterBar({
    super.key,
    required this.filters,
    required this.onFromYearChanged,
    required this.onToYearChanged,
    required this.onPresetSelected,
    required this.onClearFilters,
  });

  List<int> _yearOptions(int currentYear) {
    final years = <int>{
      for (var y = currentYear + 1; y >= 2020; y--) y,
      if (filters.fromYear != null) filters.fromYear!,
      if (filters.toYear != null) filters.toYear!,
    }.toList()..sort((a, b) => b.compareTo(a));
    return years;
  }

  @override
  Widget build(BuildContext context) {
    final currentYear = DateTime.now().year;
    final years = _yearOptions(currentYear);

    final isAllYears = !filters.hasActiveFilters;
    final isLast3Years =
        filters.fromYear == currentYear - 2 && filters.toYear == currentYear;
    final isLast5Years =
        filters.fromYear == currentYear - 4 && filters.toYear == currentYear;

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
                Icons.date_range_rounded,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  appTr('Khoảng Năm Tài Chính Quỹ Chung'),
                  style: TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.ink,
                  ),
                ),
              ),
              if (filters.hasActiveFilters)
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
              final fromField = _YearDropdown(
                label: appTr('Từ năm'),
                emptyLabel: appTr('Từ năm đầu tiên'),
                value: filters.fromYear,
                years: years,
                onChanged: onFromYearChanged,
              );
              final toField = _YearDropdown(
                label: appTr('Đến năm'),
                emptyLabel: appTr('Đến năm hiện tại'),
                value: filters.toYear,
                years: years,
                onChanged: onToYearChanged,
              );

              if (constraints.maxWidth >= 680) {
                return Row(
                  children: [
                    Expanded(child: fromField),
                    const SizedBox(width: 12),
                    Expanded(child: toField),
                  ],
                );
              }
              return Column(
                children: [fromField, const SizedBox(height: 10), toField],
              );
            },
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                appTr('Chọn nhanh:'),
                style: TextStyle(
                  fontFamily: AppTypography.sans,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.inkSecondary,
                ),
              ),
              _PresetChip(
                label: appTr('Tất cả các năm'),
                selected: isAllYears,
                onSelected: () =>
                    onPresetSelected(const AnnualFundFlowFiltersModel()),
              ),
              _PresetChip(
                label: appTr('3 năm gần nhất'),
                selected: isLast3Years,
                onSelected: () => onPresetSelected(
                  AnnualFundFlowFiltersModel(
                    fromYear: currentYear - 2,
                    toYear: currentYear,
                  ),
                ),
              ),
              _PresetChip(
                label: appTr('5 năm gần nhất'),
                selected: isLast5Years,
                onSelected: () => onPresetSelected(
                  AnnualFundFlowFiltersModel(
                    fromYear: currentYear - 4,
                    toYear: currentYear,
                  ),
                ),
              ),
            ],
          ),
          if (!filters.isValidRange) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: AppColors.dangerSoft,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFCA5A5)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 16,
                    color: AppColors.danger,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      appTr(
                        'Năm bắt đầu phải nhỏ hơn hoặc bằng năm kết thúc (trong khoảng 1900–2100).',
                      ),
                      style: TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.danger,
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

class _YearDropdown extends StatelessWidget {
  final String label;
  final String emptyLabel;
  final int? value;
  final List<int> years;
  final ValueChanged<int?> onChanged;

  const _YearDropdown({
    required this.label,
    required this.emptyLabel,
    required this.value,
    required this.years,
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
        child: DropdownButton<int?>(
          menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
          borderRadius: AppTheme.dropdownBorderRadius,
          dropdownColor: AppColors.surface,
          icon: AppTheme.dropdownIcon,
          isExpanded: true,
          value: value,
          items: [
            DropdownMenuItem<int?>(value: null, child: Text(emptyLabel)),
            for (final y in years)
              DropdownMenuItem<int?>(value: y, child: Text(appTr('Năm $y'))),
          ],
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

class _PresetChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onSelected;

  const _PresetChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontFamily: AppTypography.sans,
          fontSize: 12,
          fontWeight: selected ? FontWeight.bold : FontWeight.w500,
          color: selected ? Colors.white : AppColors.inkSecondary,
        ),
      ),
      selected: selected,
      selectedColor: AppColors.primary,
      backgroundColor: AppColors.canvas,
      side: BorderSide(
        color: selected ? AppColors.primary : const Color(0xFFE0D7CE),
      ),
      onSelected: (_) => onSelected(),
    );
  }
}
