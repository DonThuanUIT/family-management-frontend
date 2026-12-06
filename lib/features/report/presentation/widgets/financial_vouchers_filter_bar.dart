import 'package:flutter/material.dart';

import '../../../event/data/models/event_models.dart';
import '../../data/models/financial_vouchers_report_models.dart';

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
            fallbackEventName ?? 'Sự kiện ($selectedEventId)',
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
        border: Border.all(color: const Color(0xFFE8DFD8)),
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
                color: Color(0xFF7A1518),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Bộ Lọc Chứng Từ Sự Kiện',
                  style: TextStyle(
                    fontFamily: 'Be Vietnam Pro',
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1F1610),
                  ),
                ),
              ),
              if (hasClearable)
                TextButton.icon(
                  onPressed: onClearFilters,
                  icon: const Icon(Icons.clear_all_rounded, size: 16),
                  label: const Text('Xóa lọc', style: TextStyle(fontSize: 12)),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF7A1518),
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
                  labelText: 'Kỳ lễ / Sự kiện',
                  labelStyle: const TextStyle(
                    fontFamily: 'Be Vietnam Pro',
                    fontSize: 12,
                    color: Color(0xFF6B584E),
                  ),
                  filled: true,
                  fillColor: const Color(0xFFFAF8F5),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE5DDD5)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE5DDD5)),
                  ),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String?>(
                    isExpanded: true,
                    value: effectiveDropdownValue,
                    hint: const Text(
                      'Chọn sự kiện dòng họ',
                      style: TextStyle(fontSize: 12.5),
                    ),
                    items: eventItems,
                    onChanged: onEventChanged,
                    style: const TextStyle(
                      fontFamily: 'Be Vietnam Pro',
                      fontSize: 12.5,
                      color: Color(0xFF1F1610),
                    ),
                  ),
                ),
              );

              final searchField = TextField(
                controller: searchController,
                onChanged: onSearchChanged,
                style: const TextStyle(
                  fontFamily: 'Be Vietnam Pro',
                  fontSize: 12.5,
                  color: Color(0xFF1F1610),
                ),
                decoration: InputDecoration(
                  hintText: 'Tìm mã phiếu, người liên quan, hạng mục...',
                  hintStyle: const TextStyle(
                    fontFamily: 'Be Vietnam Pro',
                    fontSize: 12,
                    color: Color(0xFF8A7A70),
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    size: 18,
                    color: Color(0xFF7A1518),
                  ),
                  suffixIcon: searchController.text.isNotEmpty
                      ? IconButton(
                          tooltip: 'Xóa tìm kiếm',
                          icon: const Icon(Icons.close_rounded, size: 17),
                          onPressed: () {
                            searchController.clear();
                            onSearchChanged('');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: const Color(0xFFFAF8F5),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE5DDD5)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE5DDD5)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: Color(0xFF7A1518),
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
              const Text(
                'Loại chứng từ:',
                style: TextStyle(
                  fontFamily: 'Be Vietnam Pro',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF5C4A42),
                ),
              ),
              for (final type in FinancialVoucherTypeFilter.values)
                ChoiceChip(
                  label: Text(
                    type.fullLabel,
                    style: TextStyle(
                      fontFamily: 'Be Vietnam Pro',
                      fontSize: 12,
                      fontWeight: selectedType == type
                          ? FontWeight.bold
                          : FontWeight.w500,
                      color: selectedType == type
                          ? Colors.white
                          : const Color(0xFF4A3B32),
                    ),
                  ),
                  selected: selectedType == type,
                  selectedColor: const Color(0xFF7A1518),
                  backgroundColor: const Color(0xFFFAF8F5),
                  side: BorderSide(
                    color: selectedType == type
                        ? const Color(0xFF7A1518)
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
