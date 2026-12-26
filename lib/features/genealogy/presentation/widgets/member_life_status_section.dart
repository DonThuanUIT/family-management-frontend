import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/formatters.dart';
import '../providers/genealogy_providers.dart';

import '../../../../core/l10n/app_translator.dart';

/// US-27 profile information from the existing privacy-filtered member query.
class MemberLifeStatusSection extends ConsumerWidget {
  final String memberId;
  const MemberLifeStatusSection({super.key, required this.memberId});
  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(clanMembersProvider)
      .when(
        loading: () => Padding(
          padding: EdgeInsets.all(8),
          child: Text(appTr('Đang tải tình trạng...')),
        ),
        error: (_, _) => TextButton(
          onPressed: () => ref.invalidate(clanMembersProvider),
          child: Text(appTr('Thử lại tình trạng thành viên')),
        ),
        data: (members) {
          final found = members.where((m) => m.memberId == memberId);
          if (found.isEmpty) {
            return Text(appTr('Không tìm thấy tình trạng thành viên.'));
          }
          final member = found.first;
          return Column(
            children: [
              Text(
                member.isDeceased ? appTr('Đã mất') : appTr('Còn sống'),
                key: const Key('member_life_status'),
              ),
              if (member.isDeceased && member.deathDate != null)
                Text(
                  appTr(
                    'Ngày mất: ${AppFormatters.formatDate(member.deathDate!)}',
                  ),
                ),
              if (member.isDeceased && member.deathDateLunar != null)
                Text(appTr('Giỗ âm lịch: ${member.deathDateLunar}')),
            ],
          );
        },
      );
}
