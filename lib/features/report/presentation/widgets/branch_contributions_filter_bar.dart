import 'package:flutter/material.dart';

import '../../../event/data/models/event_models.dart';
import '../../data/models/branch_contributions_report_models.dart';
import 'contributions_report_filter_bar.dart';

/// Thanh bộ lọc cho Báo cáo Đóng góp theo Nhánh: Sự kiện, Năm, và Phạm vi Chi/Nhánh.
class BranchContributionsFilterBar extends StatelessWidget {
  final BranchContributionsFiltersModel filters;
  final List<EventModel> events;
  final List<BranchFilterOption> branches;
  final bool isBranchScoped;
  final String? managedBranchName;
  final ValueChanged<String?> onEventChanged;
  final ValueChanged<int?> onYearChanged;
  final ValueChanged<String?> onBranchChanged;
  final VoidCallback onClearFilters;

  const BranchContributionsFilterBar({
    super.key,
    required this.filters,
    required this.events,
    required this.branches,
    required this.isBranchScoped,
    this.managedBranchName,
    required this.onEventChanged,
    required this.onYearChanged,
    required this.onBranchChanged,
    required this.onClearFilters,
  });

  List<int> _yearOptions() {
    final currentYear = DateTime.now().year;
    final years = <int>{
      for (var y = currentYear + 1; y >= currentYear - 5; y--) y,
      2026,
      2025,
      2024,
      if (filters.year != null) filters.year!,
    }.toList()..sort((a, b) => b.compareTo(a));
    return years;
  }

  @override
  Widget build(BuildContext context) {
    final hasClearable =
        filters.eventId != null ||
        filters.year != null ||
        (!isBranchScoped && filters.branchId != null);

    final eventItems = <DropdownMenuItem<String?>>[
      const DropdownMenuItem<String?>(
        value: null,
        child: Text('Tất cả sự kiện dòng họ'),
      ),
      for (final e in events)
        DropdownMenuItem<String?>(
          value: e.eventId,
          child: Text(e.eventName, overflow: TextOverflow.ellipsis),
        ),
      if (filters.eventId != null &&
          !events.any((e) => e.eventId == filters.eventId))
        DropdownMenuItem<String?>(
          value: filters.eventId,
          child: Text(filters.eventName ?? 'Sự kiện (${filters.eventId})'),
        ),
    ];

    final years = _yearOptions();
    final yearItems = <DropdownMenuItem<int?>>[
      const DropdownMenuItem<int?>(value: null, child: Text('Tất cả các năm')),
      for (final y in years)
        DropdownMenuItem<int?>(value: y, child: Text('Năm $y')),
    ];

    final branchItems = <DropdownMenuItem<String?>>[
      const DropdownMenuItem<String?>(
        value: null,
        child: Text('Toàn dòng họ (mọi cành nhánh)'),
      ),
      for (final b in branches)
        DropdownMenuItem<String?>(
          value: b.branchId,
          child: Text(b.label, overflow: TextOverflow.ellipsis),
        ),
      if (filters.branchId != null &&
          !branches.any((b) => b.branchId == filters.branchId))
        DropdownMenuItem<String?>(
          value: filters.branchId,
          child: Text('Cây nhánh (${filters.branchId})'),
        ),
    ];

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
                  'Bộ Lọc So Sánh Theo Nhánh',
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
              final eventField = _FilterDropdownField<String?>(
                label: 'Kỳ lễ / Sự kiện',
                value: filters.eventId,
                items: eventItems,
                onChanged: onEventChanged,
              );
              final yearField = _FilterDropdownField<int?>(
                label: 'Năm đóng góp',
                value: filters.year,
                items: yearItems,
                onChanged: onYearChanged,
              );
              final branchField = isBranchScoped
                  ? _LockedSubtreeChip(
                      label:
                          managedBranchName != null &&
                              managedBranchName!.trim().isNotEmpty
                          ? '$managedBranchName (và nhánh con)'
                          : 'Chi nhánh quản lý & nhánh con',
                    )
                  : _FilterDropdownField<String?>(
                      label: 'Phạm vi cây nhánh',
                      value: filters.branchId,
                      items: branchItems,
                      onChanged: onBranchChanged,
                    );

              if (constraints.maxWidth >= 820) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: eventField),
                    const SizedBox(width: 12),
                    Expanded(flex: 2, child: yearField),
                    const SizedBox(width: 12),
                    Expanded(flex: 3, child: branchField),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  eventField,
                  const SizedBox(height: 10),
                  yearField,
                  const SizedBox(height: 10),
                  branchField,
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _FilterDropdownField<T> extends StatelessWidget {
  final String label;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  const _FilterDropdownField({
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
          fontFamily: 'Be Vietnam Pro',
          fontSize: 12,
          color: Color(0xFF6B584E),
        ),
        filled: true,
        fillColor: const Color(0xFFFAF8F5),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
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
        child: DropdownButton<T>(
          isExpanded: true,
          value: value,
          items: items,
          onChanged: onChanged,
          style: const TextStyle(
            fontFamily: 'Be Vietnam Pro',
            fontSize: 12.5,
            color: Color(0xFF1F1610),
          ),
        ),
      ),
    );
  }
}

class _LockedSubtreeChip extends StatelessWidget {
  final String label;

  const _LockedSubtreeChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E8),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFEAD49A)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.account_tree_outlined,
            size: 16,
            color: Color(0xFF8A520B),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Phạm vi Trưởng chi',
                  style: TextStyle(
                    fontFamily: 'Be Vietnam Pro',
                    fontSize: 10.5,
                    color: Color(0xFF8A520B),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  label,
                  style: const TextStyle(
                    fontFamily: 'Be Vietnam Pro',
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2B1810),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const Icon(Icons.lock_outline, size: 15, color: Color(0xFF8A520B)),
        ],
      ),
    );
  }
}
