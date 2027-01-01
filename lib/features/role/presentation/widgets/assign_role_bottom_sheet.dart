import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../event/presentation/providers/event_providers.dart';
import '../../data/models/role_models.dart';
import '../providers/role_providers.dart';
import '../../../../core/theme/app_theme.dart';

import '../../../../core/l10n/app_translator.dart';

class AssignRoleBottomSheet extends ConsumerStatefulWidget {
  final RoleScopeType initialScope;
  final String? initialTargetId;
  final AssignableRoleCode? initialRole;

  const AssignRoleBottomSheet({
    super.key,
    this.initialScope = RoleScopeType.branch,
    this.initialTargetId,
    this.initialRole,
  });

  @override
  ConsumerState<AssignRoleBottomSheet> createState() =>
      _AssignRoleBottomSheetState();
}

class _AssignRoleBottomSheetState extends ConsumerState<AssignRoleBottomSheet> {
  late RoleScopeType _selectedScope;
  late AssignableRoleCode _selectedEventRole;
  String? _selectedBranchId;
  String? _selectedEventId;
  String? _selectedMemberId;

  final _searchController = TextEditingController();
  final _reasonController = TextEditingController(
    text: appTr('Bổ nhiệm nhân sự theo nghị quyết Ban quản lý dòng họ'),
  );

  bool _isSubmitting = false;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    _selectedScope = widget.initialScope;
    _selectedEventRole =
        widget.initialRole ?? AssignableRoleCode.headOfOrganizer;
    if (_selectedScope == RoleScopeType.branch) {
      _selectedBranchId = widget.initialTargetId;
    } else {
      _selectedEventId = widget.initialTargetId;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _submitAssignment() async {
    if (_selectedMemberId == null || _selectedMemberId!.isEmpty) {
      setState(() {
        _validationError = appTr('Vui lòng chọn thành viên được giao quyền!');
      });
      return;
    }

    final String finalRoleCode;
    final String finalScopeId;

    if (_selectedScope == RoleScopeType.branch) {
      if (_selectedBranchId == null || _selectedBranchId!.isEmpty) {
        setState(() {
          _validationError = appTr('Vui lòng chọn chi nhánh cần bổ nhiệm!');
        });
        return;
      }
      finalRoleCode = AssignableRoleCode.roleBranchHead.code;
      finalScopeId = _selectedBranchId!;
    } else {
      final openEvents = ref
          .read(eventListProvider)
          .events
          .where((e) => !e.isClosed)
          .toList();
      if (_selectedEventId == null ||
          _selectedEventId!.isEmpty ||
          !openEvents.any((e) => e.eventId == _selectedEventId)) {
        setState(() {
          _validationError = appTr(
            'Vui lòng chọn sự kiện đang mở (chưa khóa sổ) để chỉ định vai trò!',
          );
        });
        return;
      }
      finalRoleCode = _selectedEventRole.code;
      finalScopeId = _selectedEventId!;
    }

    final reason = _reasonController.text.trim();
    if (reason.isEmpty) {
      setState(() {
        _validationError = appTr('Vui lòng nhập lý do chỉ định vai trò!');
      });
      return;
    }

    setState(() {
      _validationError = null;
      _isSubmitting = true;
    });

    final request = RoleAssignmentRequestDto(
      memberId: _selectedMemberId!,
      roleCode: finalRoleCode,
      scopeType: _selectedScope.code,
      scopeId: finalScopeId,
      description: reason,
    );

    final success = await ref
        .read(roleManagementProvider.notifier)
        .assignRole(request);

    if (mounted) {
      setState(() => _isSubmitting = false);
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop(success);

      messenger.showSnackBar(
        SnackBar(
          content: Text(
            success
                ? appTr('Đã chỉ định vai trò thành công và lưu vào lịch sử!')
                : ref.read(roleManagementProvider).errorMessage ??
                      appTr('Không thể chỉ định vai trò'),
          ),
          backgroundColor: success ? AppColors.emerald : AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final roleState = ref.watch(roleManagementProvider);
    final eventState = ref.watch(eventListProvider);

    final branches = roleState.overview?.branches ?? [];
    final members = roleState.overview?.members ?? [];
    final openEvents = eventState.events.where((e) => !e.isClosed).toList();
    final hasClosedOnlySelection =
        _selectedScope == RoleScopeType.event && openEvents.isEmpty;

    // Default branch and open event if not selected yet (never select a closed event)
    if (_selectedBranchId == null && branches.isNotEmpty) {
      _selectedBranchId = branches.first.branchId;
    }
    if (_selectedEventId == null && openEvents.isNotEmpty) {
      _selectedEventId = openEvents.first.eventId;
    } else if (_selectedEventId != null &&
        !openEvents.any((e) => e.eventId == _selectedEventId)) {
      _selectedEventId = openEvents.isNotEmpty
          ? openEvents.first.eventId
          : null;
    }

    final query = _searchController.text.toLowerCase().trim();
    final filteredMembers = members.where((m) {
      if (query.isEmpty) return true;
      return m.fullName.toLowerCase().contains(query) ||
          (m.branchName?.toLowerCase().contains(query) ?? false);
    }).toList();

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 600,
          maxHeight: MediaQuery.sizeOf(context).height * 0.90,
        ),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Drag handle
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: AppColors.borderStrong,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),

                // Header
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.how_to_reg,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            appTr('Chỉ Định Quyền & Vai trò'),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppColors.ink,
                            ),
                          ),
                          Text(
                            appTr('Cập nhật phân quyền và lưu vào lịch sử'),
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const Divider(height: 24, color: AppColors.surfaceSubtle),

                // Step 1: Chọn Phạm Vi
                Row(
                  children: [
                    _buildStepBadge(1),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        appTr('Chọn phạm vi phân quyền:'),
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                Row(
                  children: [
                    Expanded(
                      child: _buildScopeCard(
                        scope: RoleScopeType.branch,
                        title: appTr('Cấp Chi Nhánh'),
                        subtitle: appTr('Bổ nhiệm Trưởng Chi'),
                        icon: Icons.account_tree_outlined,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildScopeCard(
                        scope: RoleScopeType.event,
                        title: appTr('Cấp Sự Kiện'),
                        subtitle: appTr('BTC, Thủ Quỹ, Điều Phối'),
                        icon: Icons.festival_outlined,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Conditional dropdown based on Scope
                if (_selectedScope == RoleScopeType.branch) ...[
                  Text(
                    appTr('Chọn Chi Nhánh:'),
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  DropdownButtonFormField<String>(
                    menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
                    borderRadius: AppTheme.dropdownBorderRadius,
                    dropdownColor: AppColors.surface,
                    icon: AppTheme.dropdownIcon,
                    key: const ValueKey('assign-branch'),
                    initialValue: _selectedBranchId,
                    isExpanded: true,
                    style: AppTheme.dropdownTextStyle,
                    decoration: _inputDecoration(),
                    items: branches
                        .map(
                          (b) => DropdownMenuItem(
                            value: b.branchId,
                            child: Text(
                              '${b.branchName} ${b.hasRepresentative ? "(${appTr("Đang có")}: ${b.representativeFullName})" : "(${appTr("Chưa có Trưởng chi")})"}',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: b.hasRepresentative
                                    ? FontWeight.normal
                                    : FontWeight.bold,
                                color: b.hasRepresentative
                                    ? AppColors.ink
                                    : AppColors.danger,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedBranchId = val);
                    },
                  ),
                ] else ...[
                  Text(
                    appTr('Chọn Sự Kiện Cụ Thể:'),
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  if (openEvents.isEmpty)
                    Container(
                      key: const Key('assign_role_no_open_events_notice'),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.borderStrong),
                      ),
                      child: Text(
                        appTr(
                          'Không có sự kiện đang mở để chỉ định vai trò (các sự kiện đã khóa sổ ở chế độ Chỉ đọc).',
                        ),
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                    )
                  else
                    DropdownButtonFormField<String>(
                      menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
                      borderRadius: AppTheme.dropdownBorderRadius,
                      dropdownColor: AppColors.surface,
                      icon: AppTheme.dropdownIcon,
                      key: const ValueKey('assign-event'),
                      initialValue: _selectedEventId,
                      isExpanded: true,
                      style: AppTheme.dropdownTextStyle,
                      decoration: _inputDecoration(),
                      items: openEvents
                          .map(
                            (e) => DropdownMenuItem(
                              value: e.eventId,
                              child: Text(
                                e.eventName,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedEventId = val);
                      },
                    ),
                  const SizedBox(height: 10),
                  Text(
                    appTr('Chọn vai trò trong sự kiện:'),
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: _buildRoleChip(
                          AssignableRoleCode.headOfOrganizer,
                          appTr('Trưởng BTC'),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _buildRoleChip(
                          AssignableRoleCode.eventTreasurer,
                          appTr('Thủ Quỹ'),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _buildRoleChip(
                          AssignableRoleCode.organizerMember,
                          appTr('Thành Viên'),
                        ),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 16),

                // Step 2: Chọn Thành Viên
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildStepBadge(2),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            appTr('Chọn thành viên được phân quyền:'),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.verified_user,
                          size: 13,
                          color: AppColors.emerald,
                        ),
                        SizedBox(width: 3),
                        Flexible(
                          child: Text(
                            appTr('Chỉ chọn tài khoản đang hoạt động'),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: AppColors.emerald,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Search box
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontSize: 12),
                  decoration: InputDecoration(
                    hintText: appTr('Tìm theo tên hoặc chi tộc...'),
                    hintStyle: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.inkMuted,
                    ),
                    prefixIcon: const Icon(Icons.search, size: 18),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    filled: true,
                    fillColor: AppColors.surfaceSubtle,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // Member list container
                Container(
                  constraints: const BoxConstraints(maxHeight: 170),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.surfaceSubtle),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: filteredMembers.isEmpty
                      ? Center(
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: Text(
                              appTr('Không tìm thấy thành viên nào'),
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.inkMuted,
                              ),
                            ),
                          ),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          padding: const EdgeInsets.all(6),
                          itemCount: filteredMembers.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 4),
                          itemBuilder: (context, index) {
                            final member = filteredMembers[index];
                            final isSelected =
                                _selectedMemberId == member.memberId;
                            final isInactive = !member.hasActiveAccount;

                            return InkWell(
                              onTap: () {
                                if (isInactive) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        appTr(
                                          'Thành viên chưa kích hoạt tài khoản! Vui lòng chọn thành viên đã kích hoạt.',
                                        ),
                                      ),
                                      backgroundColor: AppColors.danger,
                                    ),
                                  );
                                  return;
                                }
                                setState(
                                  () => _selectedMemberId = member.memberId,
                                );
                              },
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppColors.primarySoft.withAlpha(120)
                                      : (isInactive
                                            ? AppColors.canvas
                                            : Colors.white),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: isSelected
                                        ? AppColors.primary
                                        : AppColors.surfaceSubtle,
                                    width: isSelected ? 1.5 : 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 14,
                                      backgroundColor: isSelected
                                          ? AppColors.primary
                                          : AppColors.surfaceSubtle,
                                      foregroundColor: isSelected
                                          ? Colors.white
                                          : AppColors.inkSecondary,
                                      child: Text(
                                        member.fullName.isNotEmpty
                                            ? member.fullName[0].toUpperCase()
                                            : '?',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            member.fullName,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: isInactive
                                                  ? AppColors.inkMuted
                                                  : AppColors.ink,
                                            ),
                                          ),
                                          Text(
                                            member.branchName ??
                                                appTr('Chưa phân chi'),
                                            style: const TextStyle(
                                              fontSize: 10,
                                              color: AppColors.inkMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: member.hasActiveAccount
                                            ? AppColors.emeraldSoft
                                            : AppColors.border,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        member.hasActiveAccount
                                            ? appTr('Đang hoạt động')
                                            : appTr('Chưa kích hoạt'),
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.bold,
                                          color: member.hasActiveAccount
                                              ? AppColors.emerald
                                              : AppColors.inkMuted,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
                const SizedBox(height: 16),

                // Step 3: Lý do chỉ định
                Row(
                  children: [
                    _buildStepBadge(3),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        appTr('Lý Do Chỉ Định (Ghi vào lịch sử hệ thống):'),
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _reasonController,
                  style: const TextStyle(fontSize: 12),
                  onChanged: (_) {
                    if (_validationError != null) {
                      setState(() => _validationError = null);
                    }
                  },
                  decoration: _inputDecoration(
                    hintText: appTr('Nhập lý do hoặc căn cứ quyết định...'),
                  ),
                ),
                if (_validationError != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.dangerSoft,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.danger.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 16,
                          color: AppColors.danger,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _validationError!,
                            style: const TextStyle(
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
                const SizedBox(height: 20),

                // Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isSubmitting
                            ? null
                            : () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          side: const BorderSide(color: AppColors.borderStrong),
                        ),
                        child: Text(
                          appTr('Hủy Bỏ'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.inkSecondary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: (_isSubmitting || hasClosedOnlySelection)
                            ? null
                            : _submitAssignment,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 12,
                          ),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                appTr('Xác Nhận Chỉ Định'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepBadge(int number) {
    return Container(
      width: 18,
      height: 18,
      decoration: const BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        '$number',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildScopeCard({
    required RoleScopeType scope,
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    final isSelected = _selectedScope == scope;
    return InkWell(
      onTap: () => setState(() => _selectedScope = scope),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primarySoft.withAlpha(100)
              : AppColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: isSelected
                      ? AppColors.primary
                      : AppColors.inkSecondary,
                ),
                Icon(
                  isSelected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  size: 16,
                  color: isSelected ? AppColors.primary : AppColors.inkMuted,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: isSelected ? AppColors.primary : AppColors.ink,
              ),
            ),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 9.5,
                color: AppColors.inkSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoleChip(AssignableRoleCode role, String label) {
    final isSelected = _selectedEventRole == role;
    return InkWell(
      onTap: () => setState(() => _selectedEventRole = role),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primarySoft : AppColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? AppColors.primary : AppColors.ink,
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({String? hintText}) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(fontSize: 11.5, color: AppColors.inkMuted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      filled: true,
      fillColor: AppColors.surfaceSubtle,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
    );
  }
}
