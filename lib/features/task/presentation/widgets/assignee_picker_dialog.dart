import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_client.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth/data/models/auth_models.dart';
import '../../../event/data/models/event_models.dart';
import '../../../genealogy/presentation/providers/genealogy_providers.dart';

import '../../../../core/l10n/app_translator.dart';

/// Kết quả lựa chọn đối tượng nhận việc từ Assignee Picker.
class AssigneeSelection {
  final String? memberId;
  final String? memberName;
  final String? branchId;
  final String? branchName;

  const AssigneeSelection({
    this.memberId,
    this.memberName,
    this.branchId,
    this.branchName,
  });

  bool get isAssigned =>
      (memberId != null && memberId!.isNotEmpty) ||
      (branchId != null && branchId!.isNotEmpty);

  String get displayName {
    if (memberName != null && memberName!.isNotEmpty) {
      if (branchName != null && branchName!.isNotEmpty) {
        return '$memberName ($branchName)';
      }
      return memberName!;
    }
    if (branchName != null && branchName!.isNotEmpty) {
      return branchName!;
    }
    return appTr('Chưa chỉ định');
  }
}

/// Một chi nhánh được làm phẳng từ cây phả hệ để hiển thị danh sách thụt lề.
class _FlattenedBranch {
  final String branchId;
  final String branchName;
  final int? generationLevel;
  final String? representativeName;
  final int memberCount;
  final int depth;

  const _FlattenedBranch({
    required this.branchId,
    required this.branchName,
    this.generationLevel,
    this.representativeName,
    required this.memberCount,
    required this.depth,
  });
}

/// Bộ chọn người nhận việc 2 Tab: Cá nhân & Chi nhánh (US-07 & US-25).
/// Tuân thủ quy định bảo mật US-25: Tuyệt đối không hiển thị SĐT, email, ngày sinh.
class AssigneePickerDialog extends ConsumerStatefulWidget {
  final EventModel? event;
  final AssigneeSelection? initialSelection;
  final bool allowUnassigned;

  const AssigneePickerDialog({
    super.key,
    this.event,
    this.initialSelection,
    this.allowUnassigned = true,
  });

  /// Hiển thị dạng Dialog thích ứng trên Web hoặc Bottom Sheet trên Mobile.
  static Future<AssigneeSelection?> show(
    BuildContext context, {
    EventModel? event,
    AssigneeSelection? initialSelection,
    bool allowUnassigned = true,
  }) {
    final isDesktop = MediaQuery.of(context).size.width >= 768;
    if (isDesktop) {
      return showDialog<AssigneeSelection>(
        context: context,
        builder: (_) => AssigneePickerDialog(
          event: event,
          initialSelection: initialSelection,
          allowUnassigned: allowUnassigned,
        ),
      );
    } else {
      return showModalBottomSheet<AssigneeSelection>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => FractionallySizedBox(
          heightFactor: 0.85,
          child: AssigneePickerDialog(
            event: event,
            initialSelection: initialSelection,
            allowUnassigned: allowUnassigned,
          ),
        ),
      );
    }
  }

  @override
  ConsumerState<AssigneePickerDialog> createState() =>
      _AssigneePickerDialogState();
}

class _AssigneePickerDialogState extends ConsumerState<AssigneePickerDialog>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  bool _isLoadingBranches = false;
  String? _branchError;
  List<_FlattenedBranch> _flattenedBranches = [];

  AssigneeSelection? _currentSelection;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _currentSelection = widget.initialSelection;
    _loadBranchTree();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadBranchTree() async {
    setState(() {
      _isLoadingBranches = true;
      _branchError = null;
    });

    try {
      final dio = ref.read(dioClientProvider);
      final response = await dio.get('/branches/tree');
      if (!mounted) return;
      final data = response.data;
      if (data is Map<String, dynamic> && data['data'] != null) {
        final treeRoot = OnboardingBranchTreeNodeDto.fromJson(
          data['data'] as Map<String, dynamic>,
        );
        final list = <_FlattenedBranch>[];
        _flattenNode(treeRoot, 0, list);
        setState(() {
          _flattenedBranches = list;
          _isLoadingBranches = false;
        });
      } else {
        throw FormatException(appTr('Dữ liệu cây chi nhánh không hợp lệ'));
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _branchError = appTr('Không thể tải cây chi nhánh.');
        _isLoadingBranches = false;
      });
    }
  }

  void _flattenNode(
    OnboardingBranchTreeNodeDto node,
    int depth,
    List<_FlattenedBranch> target,
  ) {
    target.add(
      _FlattenedBranch(
        branchId: node.branchId,
        branchName: node.branchName,
        generationLevel: node.generationLevel,
        representativeName: node.representativeName,
        memberCount: node.memberCount,
        depth: depth,
      ),
    );
    for (final child in node.children) {
      _flattenNode(child, depth + 1, target);
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.all(Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle for mobile
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryCrimson.withAlpha(20),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.assignment_ind_outlined,
                    color: AppTheme.primaryCrimson,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        appTr('Chọn Đối Tượng Nhận Việc'),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1F1610),
                        ),
                      ),
                      Text(
                        appTr(
                          'Tuân thủ bảo mật: Không để lộ SĐT, email, ngày sinh',
                        ),
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, size: 20),
                ),
              ],
            ),
          ),

          // Tabs
          TabBar(
            controller: _tabController,
            labelColor: AppTheme.primaryCrimson,
            unselectedLabelColor: const Color(0xFF6B5E55),
            indicatorColor: AppTheme.primaryCrimson,
            indicatorWeight: 2.5,
            tabs: [
              Tab(
                icon: Icon(Icons.person_outline, size: 18),
                text: appTr('Cá Nhân (Gia Phả)'),
              ),
              Tab(
                icon: Icon(Icons.account_tree_outlined, size: 18),
                text: appTr('Chi Nhánh Gia Đình'),
              ),
            ],
          ),

          const Divider(height: 1),

          // Tab Views
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [_buildMemberTab(), _buildBranchTab()],
            ),
          ),

          // Bottom Action Bar
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF9F8F6),
              border: Border(top: BorderSide(color: Colors.grey.shade200)),
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(24),
              ),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: 8,
              children: [
                if (widget.allowUnassigned)
                  TextButton.icon(
                    onPressed: () {
                      Navigator.pop(context, const AssigneeSelection());
                    },
                    icon: const Icon(Icons.clear, size: 16),
                    label: Text(appTr('Bỏ chọn người phụ trách')),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.grey.shade700,
                    ),
                  ),
                ElevatedButton(
                  onPressed: _currentSelection?.isAssigned == true
                      ? () => Navigator.pop(context, _currentSelection)
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryCrimson,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    appTr('Xác Nhận Chọn'),
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final isDesktop = MediaQuery.of(context).size.width >= 768;
    if (isDesktop) {
      return Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540, maxHeight: 620),
          child: content,
        ),
      );
    }

    return content;
  }

  /// Tab 1: Danh sách cá nhân
  Widget _buildMemberTab() {
    final members = ref.watch(clanMembersProvider);
    final rolesByMember = <String, Set<String>>{};
    for (final person in widget.event?.personnel ?? <EventPersonnelModel>[]) {
      rolesByMember
          .putIfAbsent(person.memberId, () => {})
          .add(person.roleDisplayName);
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(14),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: appTr('Tìm theo tên thành viên'),
              prefixIcon: const Icon(Icons.search, size: 20),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () {
                        setState(() => _searchController.clear());
                      },
                    )
                  : null,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
            ),
            onChanged: (val) => setState(() {}),
          ),
        ),
        Expanded(
          child: members.when(
            skipLoadingOnRefresh: false,
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(appTr('Không thể tải danh sách thành viên.')),
                  TextButton(
                    onPressed: () => ref.invalidate(clanMembersProvider),
                    child: Text(appTr('Thử lại')),
                  ),
                ],
              ),
            ),
            data: (items) {
              final query = _searchController.text.trim().toLowerCase();
              final matches = items
                  .where(
                    (member) =>
                        member.memberId.isNotEmpty &&
                        member.isActivated &&
                        !member.isDeceased &&
                        member.fullName.toLowerCase().contains(query),
                  )
                  .toList();
              if (matches.isEmpty) {
                return Center(child: Text(appTr('Không tìm thấy thành viên.')));
              }
              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                itemCount: matches.length,
                itemBuilder: (context, index) {
                  final member = matches[index];
                  final roles = rolesByMember[member.memberId];
                  return _memberTile(
                    memberId: member.memberId,
                    fullName: member.fullName,
                    subtitle: roles == null
                        ? member.roleInBranch
                        : roles.join(', '),
                    isSelected: _currentSelection?.memberId == member.memberId,
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _memberTile({
    required String memberId,
    required String fullName,
    required String subtitle,
    required bool isSelected,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: isSelected
            ? AppTheme.primaryCrimson.withAlpha(15)
            : const Color(0xFFFDFBF7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected ? AppTheme.primaryCrimson : Colors.grey.shade200,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 2,
          ),
          leading: CircleAvatar(
            backgroundColor: isSelected
                ? AppTheme.primaryCrimson
                : const Color(0xFFB8860B).withAlpha(40),
            foregroundColor: isSelected
                ? Colors.white
                : const Color(0xFF8B1E1E),
            child: Text(
              fullName.isNotEmpty ? fullName.characters.first : '?',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          title: Text(
            fullName,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
              color: const Color(0xFF1F1610),
            ),
          ),
          subtitle: Text(
            subtitle,
            style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
          ),
          trailing: isSelected
              ? const Icon(
                  Icons.check_circle,
                  color: AppTheme.primaryCrimson,
                  size: 20,
                )
              : const Icon(
                  Icons.radio_button_unchecked,
                  color: Colors.grey,
                  size: 20,
                ),
          onTap: () {
            setState(() {
              _currentSelection = AssigneeSelection(
                memberId: memberId,
                memberName: fullName,
              );
            });
          },
        ),
      ),
    );
  }

  /// Tab 2: Cây chi nhánh gia đình
  Widget _buildBranchTab() {
    if (_isLoadingBranches) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_branchError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 32),
              const SizedBox(height: 8),
              Text(
                _branchError!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: Colors.red),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _loadBranchTree,
                child: Text(appTr('Thử lại')),
              ),
            ],
          ),
        ),
      );
    }

    if (_flattenedBranches.isEmpty) {
      return Center(
        child: Text(
          appTr('Không có chi nhánh gia phả nào'),
          style: TextStyle(fontSize: 13, color: Colors.grey),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: _flattenedBranches.length,
      itemBuilder: (context, index) {
        final b = _flattenedBranches[index];
        final isSelected =
            _currentSelection?.branchId == b.branchId &&
            (_currentSelection?.memberId == null ||
                _currentSelection!.memberId!.isEmpty);

        return Padding(
          padding: EdgeInsets.only(left: b.depth * 16.0, bottom: 6),
          child: Container(
            decoration: BoxDecoration(
              color: isSelected
                  ? AppTheme.immutableLedgerTeal.withAlpha(20)
                  : const Color(0xFFFDFBF7),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected
                    ? AppTheme.immutableLedgerTeal
                    : Colors.grey.shade200,
              ),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 2,
                ),
                leading: Icon(
                  b.depth == 0
                      ? Icons.holiday_village_outlined
                      : Icons.subdirectory_arrow_right,
                  color: isSelected
                      ? AppTheme.immutableLedgerTeal
                      : const Color(0xFF8B1E1E),
                  size: 20,
                ),
                title: Text(
                  b.branchName,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                    color: const Color(0xFF1F1610),
                  ),
                ),
                subtitle: Text(
                  appTr(
                    'Đời thứ ${b.generationLevel ?? 1} • Đại diện: ${b.representativeName ?? "Chưa có"} • ${b.memberCount} thành viên',
                  ),
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                ),
                trailing: isSelected
                    ? const Icon(
                        Icons.check_circle,
                        color: AppTheme.immutableLedgerTeal,
                        size: 20,
                      )
                    : const Icon(
                        Icons.radio_button_unchecked,
                        color: Colors.grey,
                        size: 20,
                      ),
                onTap: () {
                  setState(() {
                    _currentSelection = AssigneeSelection(
                      branchId: b.branchId,
                      branchName: b.branchName,
                    );
                  });
                },
              ),
            ),
          ),
        );
      },
    );
  }
}
