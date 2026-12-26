import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/role_models.dart';
import '../providers/role_providers.dart';
import '../../../../core/theme/app_theme.dart';

import '../../../../core/l10n/app_translator.dart';

class RevokeRoleDialog extends ConsumerStatefulWidget {
  final String memberId;
  final String memberName;
  final String roleCode;
  final String roleDisplayName;
  final RoleScopeType scopeType;
  final String scopeId;
  final String scopeName;

  const RevokeRoleDialog({
    super.key,
    required this.memberId,
    required this.memberName,
    required this.roleCode,
    required this.roleDisplayName,
    required this.scopeType,
    required this.scopeId,
    required this.scopeName,
  });

  @override
  ConsumerState<RevokeRoleDialog> createState() => _RevokeRoleDialogState();
}

class _RevokeRoleDialogState extends ConsumerState<RevokeRoleDialog> {
  final _reasons = [
    appTr('Đã hoàn thành kỳ hạn phân công sự kiện'),
    appTr('Bàn giao nhiệm vụ cho người kế nhiệm'),
    appTr('Thay đổi nhân sự theo quyết định Trưởng Tộc'),
    appTr('Thành viên xin thôi nhiệm vụ'),
    appTr('Lý do khác'),
  ];

  late String _selectedReason;
  final _customReasonController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _selectedReason = _reasons.first;
  }

  @override
  void dispose() {
    _customReasonController.dispose();
    super.dispose();
  }

  Future<void> _handleRevoke() async {
    final finalReason = _selectedReason == appTr('Lý do khác')
        ? (_customReasonController.text.trim().isNotEmpty
              ? _customReasonController.text.trim()
              : appTr('Thay đổi nhân sự theo quyết định của Ban quản lý'))
        : _selectedReason;

    setState(() => _isSubmitting = true);

    final request = RoleRevocationRequestDto(
      memberId: widget.memberId,
      roleCode: widget.roleCode,
      scopeType: widget.scopeType.code,
      scopeId: widget.scopeId,
      reason: finalReason,
    );

    final success = await ref
        .read(roleManagementProvider.notifier)
        .revokeRole(request);

    if (mounted) {
      setState(() => _isSubmitting = false);
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop(success);

      messenger.showSnackBar(
        SnackBar(
          content: Text(
            success
                ? appTr(
                    'Đã thu hồi thành công vai trò "${widget.roleDisplayName}" của ${widget.memberName}!',
                  )
                : ref.read(roleManagementProvider).errorMessage ??
                      appTr('Không thể thu hồi vai trò'),
          ),
          backgroundColor: success ? AppColors.emerald : AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: Colors.white,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Icon Gavel Warning
              Center(
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.gavel,
                    color: AppColors.danger,
                    size: 26,
                  ),
                ),
              ),
              const SizedBox(height: 12),

              Text(
                appTr('Thu Hồi Vai Trò'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),

              RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.inkSecondary,
                    height: 1.4,
                  ),
                  children: [
                    TextSpan(text: appTr('Xác nhận thu hồi vai trò ')),
                    TextSpan(
                      text: widget.roleDisplayName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                    TextSpan(text: appTr(' của ')),
                    TextSpan(
                      text: widget.memberName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.ink,
                      ),
                    ),
                    TextSpan(text: appTr(' tại ')),
                    TextSpan(
                      text: widget.scopeName,
                      style: const TextStyle(
                        fontStyle: FontStyle.italic,
                        color: AppColors.goldText,
                      ),
                    ),
                    const TextSpan(text: '?'),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Reason selector
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appTr('Lý do thu hồi vào lịch sử hệ thống (Bắt buộc):'),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
                      borderRadius: AppTheme.dropdownBorderRadius,
                      dropdownColor: AppColors.surface,
                      icon: AppTheme.dropdownIcon,
                      initialValue: _selectedReason,
                      isExpanded: true,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.ink,
                      ),
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(
                            color: AppColors.borderStrong,
                          ),
                        ),
                      ),
                      items: _reasons
                          .map(
                            (r) => DropdownMenuItem(
                              value: r,
                              child: Text(r, overflow: TextOverflow.ellipsis),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _selectedReason = val);
                        }
                      },
                    ),
                    if (_selectedReason == appTr('Lý do khác')) ...[
                      const SizedBox(height: 8),
                      TextField(
                        controller: _customReasonController,
                        style: const TextStyle(fontSize: 12),
                        decoration: InputDecoration(
                          hintText: appTr('Nhập chi tiết lý do...'),
                          hintStyle: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.inkMuted,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isSubmitting
                          ? null
                          : () => Navigator.of(context).pop(false),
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
                      onPressed: _isSubmitting ? null : _handleRevoke,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.danger,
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
                              appTr('Thu Hồi Ngay'),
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
    );
  }
}
