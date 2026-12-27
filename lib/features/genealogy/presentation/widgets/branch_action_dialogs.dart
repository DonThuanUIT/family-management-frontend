import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/security/rbac_models.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/error_message_box.dart';
import '../../data/models/branch_models.dart';
import '../../data/repositories/genealogy_repository_impl.dart';
import '../providers/genealogy_providers.dart';
import '../providers/member_demographics_provider.dart';
import '../../data/models/member_demographics_models.dart';
import 'representative_handover_dialog.dart';
import '../../../../core/theme/app_typography.dart';

import '../../../../core/l10n/app_translator.dart';

/// Màu sắc chủ đạo theo phong cách Stitch Warm Editorial Heritage
const Color _kPrimaryColor = Color(0xFF8F482F);
const Color _kBorderColor = Color(0xFFDAC1BA);
const Color _kTextColor = Color(0xFF1C1C1A);
const Color _kSubtextColor = Color(0xFF54433E);
const Color _kSurfaceColor = Color(0xFFFFFFFF);

/// 1. Dialog Thêm Thành Viên Mới Vào Chi (US-26 / US-23)
class AddMemberToBranchDialog extends ConsumerStatefulWidget {
  final BranchUiDetail branch;

  const AddMemberToBranchDialog({super.key, required this.branch});

  static Future<bool?> show(BuildContext context, BranchUiDetail branch) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AddMemberToBranchDialog(branch: branch),
    );
  }

  @override
  ConsumerState<AddMemberToBranchDialog> createState() =>
      _AddMemberToBranchDialogState();
}

class _AddMemberToBranchDialogState
    extends ConsumerState<AddMemberToBranchDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _fullNameController;
  late TextEditingController _generationController;
  late TextEditingController _birthYearController;
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  String _gender = 'male';
  String? _selectedParentMemberId;
  bool _isSubmitting = false;

  int get _minAllowedGeneration => computeMinGenerationForBranch(
    branchGenerationLevel: widget.branch.generationLevel,
    hasRepresentative:
        widget.branch.representativeId != null &&
        widget.branch.representativeId!.trim().isNotEmpty,
  );

  @override
  void initState() {
    super.initState();
    _fullNameController = TextEditingController();
    _generationController = TextEditingController(
      text: '$_minAllowedGeneration',
    );
    _birthYearController = TextEditingController();
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _emailController.dispose();
    _fullNameController.dispose();
    _generationController.dispose();
    _birthYearController.dispose();
    super.dispose();
  }

  DateTime? _parseBirthDate(String input) {
    for (final pattern in const ['dd/MM/yyyy', 'yyyy-MM-dd']) {
      try {
        return DateFormat(pattern).parseStrict(input);
      } on FormatException {
        continue;
      }
    }
    return null;
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);

    try {
      final rawBirthDate = _birthYearController.text.trim();
      final parsedBirthDate = rawBirthDate.isEmpty
          ? null
          : _parseBirthDate(rawBirthDate);
      final birthDate = parsedBirthDate == null
          ? null
          : DateFormat('yyyy-MM-dd').format(parsedBirthDate);
      await ref
          .read(memberDemographicsProvider.notifier)
          .createMember(
            widget.branch.id,
            CreateMemberProfileRequest(
              fullName: _fullNameController.text.trim(),
              generation: int.parse(_generationController.text),
              gender: {
                'male': 'Male',
                'female': 'Female',
                'other': 'Other',
              }[_gender]!,
              dateOfBirth: birthDate,
              phoneNumber: _phoneController.text,
              email: _emailController.text,
              parentMemberId: _selectedParentMemberId,
            ),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(
                Icons.check_circle_outline,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  appTr(
                    'Đã thêm thành viên "${_fullNameController.text.trim()}" vào ${widget.branch.name}!',
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFF006E2A),
        ),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is DemographicsException
                ? e.message
                : appTr('Không thể thêm thành viên. Vui lòng thử lại.'),
          ),
          backgroundColor: const Color(0xFFBA1A1A),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isSubmitting,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: _kSurfaceColor,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: _kPrimaryColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.person_add_alt_1,
                            color: _kPrimaryColor,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                appTr('Thêm thành viên vào chi'),
                                style: TextStyle(
                                  fontFamily: AppTypography.sans,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: _kTextColor,
                                ),
                              ),
                              Text(
                                widget.branch.name,
                                style: const TextStyle(
                                  fontFamily: AppTypography.sans,
                                  fontSize: 12,
                                  color: _kSubtextColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.close,
                            size: 20,
                            color: _kSubtextColor,
                          ),
                          onPressed: _isSubmitting
                              ? null
                              : () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const Divider(height: 1, color: _kBorderColor),
                    const SizedBox(height: 18),

                    // Họ và tên
                    TextFormField(
                      controller: _fullNameController,
                      decoration: InputDecoration(
                        labelText: appTr('Họ và tên thành viên *'),
                        hintText: appTr('Ví dụ: Nguyễn Văn Bảo'),
                        prefixIcon: Icon(Icons.badge_outlined, size: 18),
                        border: OutlineInputBorder(),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return appTr('Vui lòng nhập họ và tên');
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),

                    // Giới tính & Đời thứ
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
                            borderRadius: AppTheme.dropdownBorderRadius,
                            dropdownColor: AppColors.surface,
                            style: AppTheme.dropdownTextStyle,
                            icon: AppTheme.dropdownIcon,
                            initialValue: _gender,
                            decoration: InputDecoration(
                              labelText: appTr('Giới tính'),
                              border: OutlineInputBorder(),
                            ),
                            items: [
                              DropdownMenuItem(
                                value: 'male',
                                child: Text(appTr('Nam')),
                              ),
                              DropdownMenuItem(
                                value: 'female',
                                child: Text(appTr('Nữ')),
                              ),
                              DropdownMenuItem(
                                value: 'other',
                                child: Text(appTr('Khác')),
                              ),
                            ],
                            onChanged: (val) {
                              if (val != null) setState(() => _gender = val);
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _generationController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: appTr('Đời thứ *'),
                              prefixIcon: Icon(Icons.timeline, size: 18),
                              border: OutlineInputBorder(),
                            ),
                            validator: (val) {
                              final numVal = int.tryParse(val ?? '');
                              final minGen = _minAllowedGeneration;
                              if (numVal == null || numVal < minGen) {
                                return appTrArgs(
                                  'Nhập đời thứ từ {min} trở lên.',
                                  {'min': minGen.toString()},
                                );
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String?>(
                      menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
                      borderRadius: AppTheme.dropdownBorderRadius,
                      dropdownColor: AppColors.surface,
                      style: AppTheme.dropdownTextStyle,
                      icon: AppTheme.dropdownIcon,
                      isExpanded: true,
                      initialValue: _selectedParentMemberId,
                      decoration: InputDecoration(
                        labelText: appTr('Cha hoặc mẹ (không bắt buộc)'),
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        DropdownMenuItem<String?>(
                          value: null,
                          child: Text(appTr('Chưa chọn cha mẹ (xếp theo đời)')),
                        ),
                        ...widget.branch.members.map(
                          (m) => DropdownMenuItem<String?>(
                            value: m.memberId,
                            child: Text(
                              appTr('${m.fullName} (Đời ${m.generation})'),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                      onChanged: _isSubmitting
                          ? null
                          : (val) {
                              setState(() {
                                _selectedParentMemberId = val;
                                if (val != null) {
                                  final parent = widget.branch.members
                                      .firstWhere(
                                        (m) => m.memberId == val,
                                        orElse: () =>
                                            widget.branch.members.first,
                                      );
                                  final nextGen = parent.generation + 1;
                                  _generationController.text =
                                      (nextGen < _minAllowedGeneration
                                              ? _minAllowedGeneration
                                              : nextGen)
                                          .toString();
                                }
                              });
                            },
                    ),
                    const SizedBox(height: 14),

                    TextFormField(
                      controller: _birthYearController,
                      keyboardType: TextInputType.datetime,
                      decoration: InputDecoration(
                        labelText: appTr('Ngày sinh (không bắt buộc)'),
                        hintText: '15/08/1990',
                        prefixIcon: Icon(
                          Icons.calendar_today_outlined,
                          size: 18,
                        ),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final date = value?.trim() ?? '';
                        if (date.isEmpty) return null;
                        final parsed = _parseBirthDate(date);
                        if (parsed == null) {
                          return appTr('Nhập ngày sinh theo mẫu 15/08/1990.');
                        }
                        if (parsed.isAfter(DateTime.now())) {
                          return appTr('Ngày sinh không được sau hôm nay.');
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),

                    TextFormField(
                      controller: _phoneController,
                      enabled: !_isSubmitting,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: appTr('Số điện thoại (tùy chọn)'),
                      ),
                      validator: (v) =>
                          v == null ||
                              v.trim().isEmpty ||
                              RegExp(r'^0[35789][0-9]{8}$').hasMatch(v.trim())
                          ? null
                          : appTr('Số điện thoại không hợp lệ'),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _emailController,
                      enabled: !_isSubmitting,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        labelText: appTr('Email (tùy chọn)'),
                      ),
                      validator: (v) =>
                          v == null ||
                              v.trim().isEmpty ||
                              (v.trim().length <= 100 &&
                                  RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                      .hasMatch(v.trim()))
                          ? null
                          : appTr('Email không hợp lệ'),
                    ),
                    const SizedBox(height: 24),
                    // Buttons
                    Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        OutlinedButton(
                          onPressed: _isSubmitting
                              ? null
                              : () => Navigator.of(context).pop(),
                          child: Text(appTr('Hủy bỏ')),
                        ),
                        ElevatedButton.icon(
                          onPressed: _isSubmitting ? null : _handleSubmit,
                          icon: _isSubmitting
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.save, size: 18),
                          label: Text(
                            _isSubmitting
                                ? appTr('Đang lưu...')
                                : appTr('Thêm thành viên'),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _kPrimaryColor,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 2. Dialog Chỉnh Sửa Thông Tin Chi Nhánh (US-02 / US-04 / US-23)
class EditBranchInfoDialog extends ConsumerStatefulWidget {
  final BranchUiDetail branch;

  const EditBranchInfoDialog({super.key, required this.branch});

  static Future<bool?> show(BuildContext context, BranchUiDetail branch) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => EditBranchInfoDialog(branch: branch),
    );
  }

  @override
  ConsumerState<EditBranchInfoDialog> createState() =>
      _EditBranchInfoDialogState();
}

class _EditBranchInfoDialogState extends ConsumerState<EditBranchInfoDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  String? _representativeId;
  late TextEditingController _descriptionController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.branch.name);
    _representativeId = widget.branch.representativeId;
    _descriptionController = TextEditingController(
      text: widget.branch.description,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    final branchTree = ref.read(branchTreeProvider).value;
    final clanMembers =
        ref.read(clanMembersProvider).value ?? const <BranchMemberItem>[];
    bool? transferRepresentative;
    String? replacementMemberId;

    if (_representativeId != null && _representativeId!.trim().isNotEmpty) {
      final branchMembers =
          ref.read(branchMembersProvider(widget.branch.id)).value ??
          const <BranchMemberItem>[];
      final selectedMember = clanMembers
          .where((m) => m.memberId == _representativeId)
          .firstOrNull;
      final highestBranchGen = findHighestEligibleGeneration(branchMembers);
      final previousBranch = findBranchRepresentedByMember(
        branchTree,
        _representativeId,
        excludeBranchId: widget.branch.id,
      );
      if (previousBranch != null && selectedMember != null) {
        final handover = await showRepresentativeHandoverDialog(
          context: context,
          selectedMember: selectedMember,
          previousBranch: previousBranch,
          targetBranchName: _nameController.text.trim(),
          clanMembers: clanMembers,
          branchTree: branchTree,
          highestAvailableGeneration: highestBranchGen,
        );
        if (!mounted || handover == null || !handover.confirmed) {
          return;
        }
        transferRepresentative = true;
        replacementMemberId = handover.replacementMemberId;
      } else if (selectedMember != null &&
          selectedMember.memberId != widget.branch.representativeId &&
          highestBranchGen != null &&
          selectedMember.generation > highestBranchGen) {
        final confirmed = await showLowerGenerationConfirmDialog(
          context: context,
          selectedMember: selectedMember,
          highestAvailableGeneration: highestBranchGen,
          targetBranchName: _nameController.text.trim(),
        );
        if (!mounted || !confirmed) {
          return;
        }
      }
    }

    setState(() => _isSaving = true);

    try {
      await ref
          .read(genealogyRepositoryProvider)
          .updateBranch(
            widget.branch.id,
            UpdateBranchRequestDto(
              branchName: _nameController.text,
              description: _descriptionController.text,
              representativeId: _representativeId,
              transferRepresentative: transferRepresentative,
              previousBranchReplacementRepresentativeId: replacementMemberId,
            ),
          );

      if (!mounted) return;
      ref.invalidate(branchTreeProvider);
      ref.invalidate(branchMembersProvider);
      ref.invalidate(clanMembersProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(
                Icons.check_circle_outline,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  appTr(
                    'Đã cập nhật thông tin "${_nameController.text.trim()}" thành công!',
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFF006E2A),
        ),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      await showErrorMessageBox(
        context: context,
        title: appTr('Không thể cập nhật chi nhánh'),
        error: e,
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: _kSurfaceColor,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _kPrimaryColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.edit_note,
                        color: _kPrimaryColor,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            appTr('Chỉnh Sửa Thông Tin Chi'),
                            style: TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: _kTextColor,
                            ),
                          ),
                          Text(
                            appTr('Cập nhật tên chi, người đại diện và phả ký'),
                            style: TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 12,
                              color: _kSubtextColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.close,
                        size: 20,
                        color: _kSubtextColor,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const Divider(height: 1, color: _kBorderColor),
                const SizedBox(height: 18),

                TextFormField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: appTr('Tên chi nhánh *'),
                    prefixIcon: Icon(Icons.account_tree_outlined, size: 18),
                    border: OutlineInputBorder(),
                  ),
                  validator: (val) => val == null || val.trim().isEmpty
                      ? appTr('Tên chi không được để trống')
                      : null,
                ),
                const SizedBox(height: 14),

                ref
                    .watch(branchMembersProvider(widget.branch.id))
                    .when(
                      loading: () => const LinearProgressIndicator(),
                      error: (_, _) => TextButton(
                        onPressed: () => ref.invalidate(
                          branchMembersProvider(widget.branch.id),
                        ),
                        child: Text(
                          appTr('Không thể tải thành viên chi. Thử lại'),
                        ),
                      ),
                      data: (rawMembers) {
                        final branchHead = ref
                            .watch(dualRbacSessionProvider)
                            .isBranchHead;
                        final branchTree = ref.watch(branchTreeProvider).value;
                        final members = filterEligibleRepresentatives(
                          rawMembers,
                          currentRepresentativeId: _representativeId,
                        );
                        return DropdownButtonFormField<String>(
                          initialValue:
                              members.any(
                                (member) =>
                                    member.memberId == _representativeId,
                              )
                              ? _representativeId
                              : null,
                          isExpanded: true,
                          menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
                          borderRadius: AppTheme.dropdownBorderRadius,
                          dropdownColor: AppColors.surface,
                          style: AppTheme.dropdownTextStyle,
                          icon: AppTheme.dropdownIcon,
                          decoration: InputDecoration(
                            labelText: appTr('Người đại diện chi / Trưởng chi'),
                            prefixIcon: Icon(
                              Icons.person_pin_outlined,
                              size: 18,
                            ),
                            border: OutlineInputBorder(),
                          ),
                          items: [
                            for (final member in members)
                              DropdownMenuItem(
                                value: member.memberId,
                                child: Text(
                                  formatRepresentativeOptionLabel(
                                    member,
                                    representedBranch:
                                        findBranchRepresentedByMember(
                                          branchTree,
                                          member.memberId,
                                          excludeBranchId: widget.branch.id,
                                        ),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: _isSaving || branchHead
                              ? null
                              : (value) =>
                                    setState(() => _representativeId = value),
                        );
                      },
                    ),
                const SizedBox(height: 14),

                TextFormField(
                  controller: _descriptionController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: appTr('Lược sử & Phả ký chi nhánh'),
                    alignLabelWithHint: true,
                    prefixIcon: Icon(Icons.history_edu_outlined, size: 18),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 24),

                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: _isSaving
                          ? null
                          : () => Navigator.of(context).pop(),
                      child: Text(appTr('Hủy bỏ')),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton.icon(
                      onPressed: _isSaving ? null : _handleSave,
                      icon: _isSaving
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.save, size: 18),
                      label: Text(
                        _isSaving
                            ? appTr('Đang lưu...')
                            : appTr('Lưu Thay Đổi'),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _kPrimaryColor,
                        foregroundColor: Colors.white,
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
}

/// 3. Dialog Điều Chuyển Thành Viên / Chi Nhánh (US-28 / US-23)
class TransferBranchMemberDialog extends ConsumerStatefulWidget {
  final BranchUiDetail currentBranch;

  const TransferBranchMemberDialog({super.key, required this.currentBranch});

  static Future<bool?> show(
    BuildContext context,
    BranchUiDetail currentBranch,
  ) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) =>
          TransferBranchMemberDialog(currentBranch: currentBranch),
    );
  }

  @override
  ConsumerState<TransferBranchMemberDialog> createState() =>
      _TransferBranchMemberDialogState();
}

class _TransferBranchMemberDialogState
    extends ConsumerState<TransferBranchMemberDialog> {
  final _formKey = GlobalKey<FormState>();
  String? _selectedMemberId;
  String? _targetBranchId;
  bool _isTransferring = false;

  @override
  void initState() {
    super.initState();
    if (widget.currentBranch.members.isNotEmpty) {
      _selectedMemberId = widget.currentBranch.members.first.memberId;
    }
  }

  Future<void> _handleTransfer() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedMemberId == null || _targetBranchId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(appTr('Vui lòng chọn thành viên và chi nhánh đích')),
          backgroundColor: Color(0xFFBA1A1A),
        ),
      );
      return;
    }

    setState(() => _isTransferring = true);
    try {
      await ref
          .read(genealogyRepositoryProvider)
          .assignMemberToBranch(_selectedMemberId!, _targetBranchId!);

      if (!mounted) return;
      ref.invalidate(branchMembersProvider(widget.currentBranch.id));
      ref.invalidate(branchMembersProvider(_targetBranchId!));
      ref.invalidate(clanMembersProvider);
      ref.invalidate(genealogyMemberListProvider);
      ref.invalidate(branchTreeProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle_outline, color: Colors.white, size: 20),
              SizedBox(width: 8),
              Expanded(
                child: Text(appTr('Điều chuyển thành viên thành công!')),
              ),
            ],
          ),
          backgroundColor: Color(0xFF006E2A),
        ),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(appTr('Lỗi: $e')),
          backgroundColor: const Color(0xFFBA1A1A),
        ),
      );
    } finally {
      if (mounted) setState(() => _isTransferring = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final members = widget.currentBranch.members;
    final branchTree = ref.watch(branchTreeProvider);
    final targets = <BranchTreeNodeDto>[];
    void addTargets(BranchTreeNodeDto node) {
      if (node.branchId != widget.currentBranch.id) targets.add(node);
      for (final child in node.children) {
        addTargets(child);
      }
    }

    if (branchTree.value case final BranchTreeNodeDto root) addTargets(root);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: _kSurfaceColor,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _kPrimaryColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.alt_route_rounded,
                        color: _kPrimaryColor,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            appTr('Điều Chuyển Thành Viên / Chi'),
                            style: TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: _kTextColor,
                            ),
                          ),
                          Text(
                            appTr('Từ: ${widget.currentBranch.name}'),
                            style: const TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 12,
                              color: _kSubtextColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.close,
                        size: 20,
                        color: _kSubtextColor,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const Divider(height: 1, color: _kBorderColor),
                const SizedBox(height: 18),

                // Chọn thành viên cần điều chuyển
                if (members.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8E1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFFFD54F)),
                    ),
                    child: Text(
                      appTr(
                        'Chi nhánh này hiện chưa có thành viên nào để điều chuyển.',
                      ),
                      style: TextStyle(fontSize: 12, color: Color(0xFF5D4037)),
                    ),
                  )
                else
                  DropdownButtonFormField<String>(
                    menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
                    borderRadius: AppTheme.dropdownBorderRadius,
                    dropdownColor: AppColors.surface,
                    style: AppTheme.dropdownTextStyle,
                    icon: AppTheme.dropdownIcon,
                    initialValue: _selectedMemberId,
                    decoration: InputDecoration(
                      labelText: appTr('Chọn thành viên cần chuyển *'),
                      prefixIcon: Icon(Icons.person_outline, size: 18),
                      border: OutlineInputBorder(),
                    ),
                    items: members.map((m) {
                      return DropdownMenuItem(
                        value: m.memberId,
                        child: Text('${m.fullName} (${m.roleInBranch})'),
                      );
                    }).toList(),
                    onChanged: (val) => setState(() => _selectedMemberId = val),
                    validator: (val) =>
                        val == null ? appTr('Vui lòng chọn thành viên') : null,
                  ),
                const SizedBox(height: 14),

                // Chọn chi nhánh đích
                DropdownButtonFormField<String>(
                  menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
                  borderRadius: AppTheme.dropdownBorderRadius,
                  dropdownColor: AppColors.surface,
                  style: AppTheme.dropdownTextStyle,
                  icon: AppTheme.dropdownIcon,
                  initialValue:
                      targets.any((item) => item.branchId == _targetBranchId)
                      ? _targetBranchId
                      : null,
                  decoration: InputDecoration(
                    labelText: appTr('Chi nhánh tiếp nhận đích *'),
                    prefixIcon: Icon(Icons.input_outlined, size: 18),
                    border: OutlineInputBorder(),
                  ),
                  hint: Text(appTr('Chọn chi nhánh đích đến')),
                  items: [
                    for (final branch in targets)
                      DropdownMenuItem(
                        value: branch.branchId,
                        child: Text(branch.branchName),
                      ),
                  ],
                  onChanged: targets.isEmpty || _isTransferring
                      ? null
                      : (val) => setState(() => _targetBranchId = val),
                  validator: (val) => val == null
                      ? appTr('Vui lòng chọn chi nhánh đích')
                      : null,
                ),
                const SizedBox(height: 14),

                if (branchTree.isLoading) const LinearProgressIndicator(),
                if (branchTree.hasError)
                  TextButton(
                    onPressed: () => ref.invalidate(branchTreeProvider),
                    child: Text(
                      appTr('Không thể tải danh sách chi nhánh. Thử lại'),
                    ),
                  ),
                const SizedBox(height: 24),

                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: _isTransferring
                          ? null
                          : () => Navigator.of(context).pop(),
                      child: Text(appTr('Hủy bỏ')),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton.icon(
                      onPressed: _isTransferring || targets.isEmpty
                          ? null
                          : _handleTransfer,
                      icon: _isTransferring
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.check, size: 18),
                      label: Text(
                        _isTransferring
                            ? appTr('Đang chuyển...')
                            : appTr('Xác Nhận Điều Chuyển'),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _kPrimaryColor,
                        foregroundColor: Colors.white,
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
}
