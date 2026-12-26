import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

import '../../../event/data/models/event_models.dart';
import '../../data/models/financial_vouchers_report_models.dart';
import '../../../../core/theme/app_theme.dart';

import '../../../../core/l10n/app_translator.dart';

/// Thanh bộ lọc cho Báo cáo Chứng từ Tài chính Sự kiện: Sự kiện, Loại chứng từ, Tìm kiếm (US-70).
class FinancialVouchersFilterBar extends StatelessWidget {
  final String? selectedEventId;
  final String? fallbackEventName;
  final List<EventModel> events;
  final FinancialVoucherTypeFilter selectedType;
  final TextEditingController searchController;
  final ValueChanged<String?> onEventChanged;
  final ValueChanged<FinancialVoucherTypeFilter> onTypeChanged;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearFilters;

  const FinancialVouchersFilterBar({
    super.key,
    required this.selectedEventId,
    this.fallbackEventName,
    required this.events,
    required this.selectedType,
    required this.searchController,
    required this.onEventChanged,
    required this.onTypeChanged,
    required this.onSearchChanged,
    required this.onClearFilters,
  });

  @override
  Widget build(BuildContext context) {
    final hasClearable =
        selectedType != FinancialVoucherTypeFilter.all ||
        searchController.text.trim().isNotEmpty;

    final eventItems = <DropdownMenuItem<String?>>[
      for (final e in events)
        DropdownMenuItem<String?>(
          value: e.eventId,
          child: Text(e.eventName, overflow: TextOverflow.ellipsis),
        ),
      if (selectedEventId != null &&
          selectedEventId!.isNotEmpty &&
          !events.any((e) => e.eventId == selectedEventId))
        DropdownMenuItem<String?>(
          value: selectedEventId,
          child: Text(
            fallbackEventName ?? appTr('Sự kiện ($selectedEventId)'),
            overflow: TextOverflow.ellipsis,
          ),
        ),
    ];

    final effectiveDropdownValue =
        selectedEventId != null &&
            eventItems.any((item) => item.value == selectedEventId)
        ? selectedEventId
        : null;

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
                Icons.filter_list_rounded,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  appTr('Bộ Lọc Chứng Từ Sự Kiện'),
                  style: TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.ink,
                  ),
                ),
              ),
              if (hasClearable)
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
              final eventField = InputDecorator(
                decoration: InputDecoration(
                  labelText: appTr('Kỳ lễ / Sự kiện'),
                  labelStyle: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 12,
                    color: AppColors.inkMuted,
                  ),
                  filled: true,
                  fillColor: AppColors.canvas,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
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
                  child: DropdownButton<String?>(
                    menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
                    borderRadius: AppTheme.dropdownBorderRadius,
                    dropdownColor: AppColors.surface,
                    icon: AppTheme.dropdownIcon,
                    isExpanded: true,
                    value: effectiveDropdownValue,
                    hint: Text(
                      appTr('Chọn sự kiện dòng họ'),
                      style: TextStyle(fontSize: 12.5),
                    ),
                    items: eventItems,
                    onChanged: onEventChanged,
                    style: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 12.5,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              );

              final searchField = TextField(
                controller: searchController,
                onChanged: onSearchChanged,
                style: const TextStyle(
                  fontFamily: AppTypography.sans,
                  fontSize: 12.5,
                  color: AppColors.ink,
                ),
                decoration: InputDecoration(
                  hintText: appTr('Tìm mã phiếu, người liên quan, hạng mục...'),
                  hintStyle: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 12,
                    color: AppColors.inkMuted,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  suffixIcon: searchController.text.isNotEmpty
                      ? IconButton(
                          tooltip: appTr('Xóa tìm kiếm'),
                          icon: const Icon(Icons.close_rounded, size: 17),
                          onPressed: () {
                            searchController.clear();
                            onSearchChanged('');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: AppColors.canvas,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: AppColors.primary,
                      width: 1.4,
                    ),
                  ),
                ),
              );

              if (constraints.maxWidth >= 760) {
                return Row(
                  children: [
                    Expanded(flex: 5, child: eventField),
                    const SizedBox(width: 12),
                    Expanded(flex: 6, child: searchField),
                  ],
                );
              }
              return Column(
                children: [eventField, const SizedBox(height: 10), searchField],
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
                appTr('Loại chứng từ:'),
                style: TextStyle(
                  fontFamily: AppTypography.sans,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.inkSecondary,
                ),
              ),
              for (final type in FinancialVoucherTypeFilter.values)
                ChoiceChip(
                  label: Text(
                    type.fullLabel,
                    style: TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 12,
                      fontWeight: selectedType == type
                          ? FontWeight.bold
                          : FontWeight.w500,
                      color: selectedType == type
                          ? Colors.white
                          : AppColors.inkSecondary,
                    ),
                  ),
                  selected: selectedType == type,
                  selectedColor: AppColors.primary,
                  backgroundColor: AppColors.canvas,
                  side: BorderSide(
                    color: selectedType == type
                        ? AppColors.primary
                        : const Color(0xFFE0D7CE),
                  ),
                  onSelected: (_) => onTypeChanged(type),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
