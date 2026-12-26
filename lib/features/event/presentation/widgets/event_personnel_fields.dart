import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../genealogy/data/models/branch_models.dart';
import '../../../genealogy/presentation/providers/genealogy_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

import '../../../../core/l10n/app_translator.dart';

class EventPersonnelFields extends ConsumerWidget {
  const EventPersonnelFields({
    super.key,
    required this.headOfOrganizer,
    required this.treasurer,
    required this.onHeadChanged,
    required this.onTreasurerChanged,
    required this.enabled,
  });

  final String? headOfOrganizer;
  final String? treasurer;
  final ValueChanged<String?> onHeadChanged;
  final ValueChanged<String?> onTreasurerChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(clanMembersProvider)
        .when(
          loading: () => const LinearProgressIndicator(),
          error: (_, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(appTr('Không thể tải danh sách thành viên dòng họ.')),
              TextButton(
                onPressed: () => ref.invalidate(clanMembersProvider),
                child: Text(appTr('Thử lại')),
              ),
            ],
          ),
          data: (members) {
            final membersById = {
              for (final member in members) member.memberId: member,
            };
            if (membersById.isEmpty) {
              return Text(appTr('Chưa có thành viên trong dòng họ này.'));
            }
            return Column(
              children: [
                _buildDropdown(
                  label: appTr('Trưởng Ban Tổ Chức (Tối đa 1)'),
                  selectedId: headOfOrganizer,
                  members: membersById,
                  onChanged: onHeadChanged,
                ),
                const SizedBox(height: 8),
                _buildDropdown(
                  label: appTr('Thủ Quỹ Sự Kiện (Tối đa 1)'),
                  selectedId: treasurer,
                  members: membersById,
                  onChanged: onTreasurerChanged,
                ),
              ],
            );
          },
        );
  }

  Widget _buildDropdown({
    required String label,
    required String? selectedId,
    required Map<String, BranchMemberItem> members,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
      borderRadius: AppTheme.dropdownBorderRadius,
      dropdownColor: AppColors.surface,
      style: AppTheme.dropdownTextStyle,
      icon: AppTheme.dropdownIcon,
      initialValue: members.containsKey(selectedId) ? selectedId : null,
      isExpanded: true,
      decoration: InputDecoration(labelText: label, isDense: true),
      items: [
        for (final member in members.values)
          DropdownMenuItem(
            value: member.memberId,
            child: Text(
              member.phone?.isNotEmpty == true
                  ? '${member.fullName} (${member.phone})'
                  : member.fullName,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: enabled ? onChanged : null,
    );
  }
}
