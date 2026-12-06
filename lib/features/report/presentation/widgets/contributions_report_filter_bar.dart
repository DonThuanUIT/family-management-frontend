import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../../event/data/models/event_models.dart';
import '../../../genealogy/data/models/branch_models.dart';
import '../../data/models/contributions_list_report_models.dart';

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
          child: Text('Sự kiện (${filters.eventId})'),
        ),
    ];

    final branchItems = <DropdownMenuItem<String?>>[
      const DropdownMenuItem<String?>(
        value: null,
        child: Text('Tất cả chi / nhánh'),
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
          child: Text('Chi (${filters.branchId})'),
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
                Icons.filter_alt_outlined,
                size: 18,
                color: Color(0xFF7A1518),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Bộ Lọc Bảng Kê Công Đức',
                  style: TextStyle(
                    fontFamily: 'Be Vietnam Pro',
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1F1610),
                  ),
                ),
              ),
              if (hasAnyClearable)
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
              final twoCols = constraints.maxWidth >= 680;
              final eventField = _LabeledDropdownField<String?>(
                label: 'Kỳ lễ / Sự kiện',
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
                          : 'Chi nhánh bạn quản lý',
                    )
                  : _LabeledDropdownField<String?>(
                      label: 'Chi / Nhánh',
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
                  const Text(
                    'Hình thức:',
                    style: TextStyle(
                      fontFamily: 'Be Vietnam Pro',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF5C4A42),
                    ),
                  ),
                  for (final option in ContributionReportTypeFilter.values)
                    ChoiceChip(
                      label: Text(
                        option.label,
                        style: TextStyle(
                          fontFamily: 'Be Vietnam Pro',
                          fontSize: 12,
                          fontWeight: activeType == option
                              ? FontWeight.bold
                              : FontWeight.w500,
                          color: activeType == option
                              ? Colors.white
                              : const Color(0xFF4A3B32),
                        ),
                      ),
                      selected: activeType == option,
                      selectedColor: const Color(0xFF7A1518),
                      backgroundColor: const Color(0xFFFAF8F5),
                      side: BorderSide(
                        color: activeType == option
                            ? const Color(0xFF7A1518)
                            : const Color(0xFFD9CFC5),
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
                    prefix: 'Từ:',
                    date: filters.from,
                    onTap: onPickFromDate,
                  ),
                  _DateFilterButton(
                    prefix: 'Đến:',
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

class _LockedBranchBadge extends StatelessWidget {
  final String branchLabel;

  const _LockedBranchBadge({required this.branchLabel});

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
                  branchLabel,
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
        : '$prefix Chọn ngày';

    return OutlinedButton.icon(
      onPressed: onTap,
      icon: const Icon(Icons.calendar_today_outlined, size: 14),
      label: Text(
        text,
        style: const TextStyle(
          fontFamily: 'Be Vietnam Pro',
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: date != null
            ? const Color(0xFF7A1518)
            : const Color(0xFF5C4A42),
        backgroundColor: date != null
            ? const Color(0xFFFDF2F2)
            : const Color(0xFFFAF8F5),
        side: BorderSide(
          color: date != null
              ? const Color(0xFF7A1518)
              : const Color(0xFFD9CFC5),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}
