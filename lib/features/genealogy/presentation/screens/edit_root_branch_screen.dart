import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/error_message_box.dart';
import '../../../../core/widgets/heritage_shell_scope.dart';
import '../../data/models/branch_models.dart';
import '../providers/genealogy_providers.dart';
import '../widgets/representative_handover_dialog.dart';

import '../../../../core/l10n/app_translator.dart';

/// Màn hình biểu mẫu chỉnh sửa thông tin Nhánh Gốc (Root Branch)
/// Đáp ứng yêu cầu Task #16 & Tuân thủ thiết kế Stitch Warm Editorial Heritage.
class EditRootBranchScreen extends ConsumerStatefulWidget {
  const EditRootBranchScreen({super.key});

  @override
  ConsumerState<EditRootBranchScreen> createState() =>
      _EditRootBranchScreenState();
}

class _EditRootBranchScreenState extends ConsumerState<EditRootBranchScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _branchNameController;
  String? _representativeId;
  late TextEditingController _descriptionController;

  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _branchNameController = TextEditingController();
    _descriptionController = TextEditingController();
  }

  @override
  void dispose() {
    _branchNameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _syncControllersWithData(RootBranchState state) {
    if (state.branch != null && !_isInitialized) {
      _branchNameController.text = state.branch!.branchName;
      _representativeId = state.branch!.representativeId;
      _descriptionController.text = state.branch!.description ?? '';
      _isInitialized = true;
    }
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final notifier = ref.read(rootBranchProvider.notifier);
    final currentBranch = ref.read(rootBranchProvider).branch;
    final branchTree = ref.read(branchTreeProvider).value;
    final clanMembers =
        ref.read(clanMembersProvider).value ?? const <BranchMemberItem>[];

    bool? transferRepresentative;
    String? replacementMemberId;

    if (_representativeId != null && _representativeId!.trim().isNotEmpty) {
      final selectedMember = clanMembers
          .where((m) => m.memberId == _representativeId)
          .firstOrNull;
      final highestGen = findHighestEligibleGeneration(clanMembers);
      final previousBranch = findBranchRepresentedByMember(
        branchTree,
        _representativeId,
        excludeBranchId: currentBranch?.branchId,
      );
      if (previousBranch != null && selectedMember != null) {
        final handover = await showRepresentativeHandoverDialog(
          context: context,
          selectedMember: selectedMember,
          previousBranch: previousBranch,
          targetBranchName: _branchNameController.text.trim(),
          clanMembers: clanMembers,
          branchTree: branchTree,
          highestAvailableGeneration: highestGen,
        );
        if (!mounted || handover == null || !handover.confirmed) {
          return;
        }
        transferRepresentative = true;
        replacementMemberId = handover.replacementMemberId;
      } else if (selectedMember != null &&
          selectedMember.memberId != currentBranch?.representativeId &&
          highestGen != null &&
          selectedMember.generation > highestGen) {
        final confirmed = await showLowerGenerationConfirmDialog(
          context: context,
          selectedMember: selectedMember,
          highestAvailableGeneration: highestGen,
          targetBranchName: _branchNameController.text.trim(),
        );
        if (!mounted || !confirmed) {
          return;
        }
      }
    }

    final request = UpdateRootBranchRequestDto(
      branchName: _branchNameController.text.trim(),
      representativeId: _representativeId,
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      transferRepresentative: transferRepresentative,
      previousBranchReplacementRepresentativeId: replacementMemberId,
    );

    final success = await notifier.updateRootBranch(request);

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle_outline, color: Colors.white),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  appTr('Cập nhật nhánh gốc thành công lên máy chủ!'),
                  style: TextStyle(
                    fontFamily: AppTypography.sans,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: AppColors.emerald,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          margin: const EdgeInsets.all(16),
        ),
      );
    } else {
      final error = ref.read(rootBranchProvider).errorMessage;
      await showErrorMessageBox(
        context: context,
        title: appTr('Không thể cập nhật nhánh gốc'),
        error:
            error ?? appTr('Không thể cập nhật nhánh gốc. Vui lòng thử lại.'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final branchState = ref.watch(rootBranchProvider);
    _syncControllersWithData(branchState);
    final isInsideShell = HeritageShellScope.isInside(context);
    final branch = branchState.branch;
    final rawMembers =
        ref.watch(clanMembersProvider).value ?? const <BranchMemberItem>[];
    final members = filterEligibleRepresentatives(
      rawMembers,
      currentRepresentativeId: _representativeId,
    );
    final branchTree = ref.watch(branchTreeProvider).value;

    final clanSubtitle = branch?.clanName.isNotEmpty == true
        ? branch!.clanName
        : (branchState.isLoading
              ? appTr('Đang tải dữ liệu...')
              : appTr('Nhánh gốc'));

    return Scaffold(
      backgroundColor: HeritageShellScope.scaffoldBackgroundColor(context),
      appBar: isInsideShell
          ? null
          : AppBar(
              backgroundColor: AppColors.surface,
              elevation: 0,
              scrolledUnderElevation: 1,
              titleSpacing: 0,
              leading: IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios_new,
                  size: 18,
                  color: AppColors.ink,
                ),
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/home');
                  }
                },
              ),
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    appTr('Biểu Mẫu Chỉnh Sửa Nhánh Gốc'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppTypography.serif,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppColors.ink,
                    ),
                  ),
                  Text(
                    clanSubtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 12,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  tooltip: appTr('Tải lại dữ liệu từ máy chủ'),
                  icon: const Icon(Icons.refresh, color: AppColors.primary),
                  onPressed: () =>
                      ref.read(rootBranchProvider.notifier).loadRootBranch(),
                ),
                const SizedBox(width: 8),
              ],
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(1),
                child: Container(color: AppColors.border, height: 1),
              ),
            ),
      body: branchState.isLoading && branch == null
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: AppColors.primary),
                  SizedBox(height: 16),
                  Text(
                    appTr('Đang tải dữ liệu nhánh gốc...'),
                    style: TextStyle(
                      color: AppColors.inkSecondary,
                      fontFamily: AppTypography.sans,
                    ),
                  ),
                ],
              ),
            )
          : branch == null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    branchState.errorMessage ??
                        appTr('Không tìm thấy nhánh gốc.'),
                  ),
                  TextButton(
                    onPressed: ref
                        .read(rootBranchProvider.notifier)
                        .loadRootBranch,
                    child: Text(appTr('Thử lại')),
                  ),
                ],
              ),
            )
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 24,
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (isInsideShell) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.border),
                              boxShadow: AppShadows.cardShadow,
                            ),
                            child: Row(
                              children: [
                                IconButton(
                                  tooltip: appTr('Quay lại'),
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(
                                    Icons.arrow_back_ios_new,
                                    size: 18,
                                    color: AppColors.ink,
                                  ),
                                  onPressed: () {
                                    if (context.canPop()) {
                                      context.pop();
                                    } else {
                                      context.go('/home');
                                    }
                                  },
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        appTr('Biểu Mẫu Chỉnh Sửa Nhánh Gốc'),
                                        style: TextStyle(
                                          fontFamily: AppTypography.serif,
                                          fontSize: 17,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.ink,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        clanSubtitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontFamily: AppTypography.sans,
                                          fontSize: 12,
                                          color: AppColors.inkSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: appTr('Tải lại dữ liệu từ máy chủ'),
                                  icon: const Icon(
                                    Icons.refresh,
                                    color: AppColors.primary,
                                  ),
                                  onPressed: () => ref
                                      .read(rootBranchProvider.notifier)
                                      .loadRootBranch(),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                        // 1. Archival Root Banner (Phong cách lưu trữ di sản)
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                AppColors.sidebarBg,
                                AppColors.sidebarSurface,
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: AppShadows.elevatedShadow,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                alignment: WrapAlignment.spaceBetween,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(
                                        alpha: 0.35,
                                      ),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: AppColors.gold.withValues(
                                          alpha: 0.45,
                                        ),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.military_tech,
                                          size: 14,
                                          color: AppColors.goldBright,
                                        ),
                                        SizedBox(width: 6),
                                        Text(
                                          appTr('CỤ KHỞI TỔ • ĐỜI 1'),
                                          style: TextStyle(
                                            fontFamily:
                                                AppTypography.monoFamily,
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.goldBright,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    appTr('MÃ: ${branch.branchId}'),
                                    style: const TextStyle(
                                      fontFamily: AppTypography.monoFamily,
                                      fontSize: 11,
                                      color: AppColors.sidebarMuted,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                branch.branchName,
                                style: const TextStyle(
                                  fontFamily: AppTypography.serif,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.sidebarText,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.person_pin,
                                    size: 15,
                                    color: AppColors.goldBright,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      appTr(
                                        'Đại diện: ${branch.representativeName ?? branch.representativeId ?? "Chưa chỉ định"}',
                                      ),
                                      style: const TextStyle(
                                        fontFamily: AppTypography.sans,
                                        fontSize: 13,
                                        color: AppColors.sidebarMuted,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.verified_user_outlined,
                                      size: 16,
                                      color: AppColors.emeraldSoft,
                                    ),
                                    SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        appTr('Dữ liệu từ máy chủ'),
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontFamily: AppTypography.sans,
                                          color: AppColors.emeraldSoft,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // 2. Thông tin quy tắc cấu trúc bất biến (System Invariant Metadata)
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                            boxShadow: AppShadows.cardShadow,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.shield_outlined,
                                    size: 18,
                                    color: AppColors.primary,
                                  ),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      appTr('Thông tin cố định của chi gốc'),
                                      style: TextStyle(
                                        fontFamily: AppTypography.serif,
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.ink,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              _buildMetadataRow(
                                appTr('Dòng tộc:'),
                                branch.clanName,
                              ),
                              _buildMetadataRow(
                                appTr('Cấp bậc thế hệ:'),
                                appTr('Đời 1 (Khởi tổ phả hệ - Cố định)'),
                              ),
                              _buildMetadataRow(
                                appTr('Nhánh trực thuộc (Cha):'),
                                appTr('Không có (Cội nguồn tối cao)'),
                              ),
                              _buildMetadataRow(
                                appTr('Mã định danh nhánh:'),
                                branch.branchId,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // 3. Biểu mẫu chỉnh sửa (Editable Fields)
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                            boxShadow: AppShadows.cardShadow,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.edit_note,
                                    size: 20,
                                    color: AppColors.primary,
                                  ),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      appTr('Thông Tin Có Thể Hiệu Chỉnh'),
                                      style: TextStyle(
                                        fontFamily: AppTypography.serif,
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.ink,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                appTr(
                                  'Cập nhật tên nhánh gốc, người đại diện và lược sử.',
                                ),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.inkSecondary,
                                  fontFamily: AppTypography.sans,
                                ),
                              ),
                              const SizedBox(height: 20),

                              // Trường 1: Tên nhánh gốc
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      appTr('Tên Nhánh Gốc'),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13.5,
                                        color: AppColors.ink,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    '*',
                                    style: TextStyle(
                                      color: AppColors.danger,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _branchNameController,
                                maxLength: 100,
                                decoration: InputDecoration(
                                  hintText: appTr(
                                    'Nhập tên nhánh gốc, ví dụ: Chi Gốc Chi gốc Nam Trung',
                                  ),
                                  hintStyle: const TextStyle(
                                    color: AppColors.inkMuted,
                                    fontSize: 13.5,
                                  ),
                                  prefixIcon: const Icon(
                                    Icons.account_tree_outlined,
                                    color: AppColors.primary,
                                    size: 20,
                                  ),
                                  filled: true,
                                  fillColor: AppColors.surfaceSubtle,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: const BorderSide(
                                      color: AppColors.borderStrong,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: const BorderSide(
                                      color: AppColors.borderStrong,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: const BorderSide(
                                      color: AppColors.primary,
                                      width: 1.5,
                                    ),
                                  ),
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return appTr(
                                      'Tên nhánh gốc không được để trống',
                                    );
                                  }
                                  if (value.trim().length > 100) {
                                    return appTr(
                                      'Tên nhánh gốc không được vượt quá 100 ký tự',
                                    );
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),

                              // Trường 2: Mã thành viên đại diện / Khởi tổ
                              Text(
                                appTr('Mã Khởi Tổ / Người Đại Diện'),
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13.5,
                                  color: AppColors.ink,
                                ),
                              ),
                              const SizedBox(height: 6),
                              DropdownButtonFormField<String>(
                                isExpanded: true,
                                menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
                                borderRadius: AppTheme.dropdownBorderRadius,
                                dropdownColor: AppColors.surface,
                                style: AppTheme.dropdownTextStyle,
                                icon: AppTheme.dropdownIcon,
                                initialValue: _representativeId ?? '',
                                items: [
                                  DropdownMenuItem(
                                    value: '',
                                    child: Text(appTr('Chưa chỉ định')),
                                  ),
                                  if (_representativeId != null &&
                                      _representativeId!.isNotEmpty &&
                                      !members.any(
                                        (member) =>
                                            member.memberId ==
                                            _representativeId,
                                      ))
                                    DropdownMenuItem(
                                      value: _representativeId,
                                      child: Text(
                                        branch.representativeName ??
                                            appTr('Người đại diện hiện tại'),
                                      ),
                                    ),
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
                                                excludeBranchId:
                                                    branch.branchId,
                                              ),
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                ],
                                onChanged: (value) =>
                                    setState(() => _representativeId = value),
                                decoration: InputDecoration(
                                  hintText: appTr('Chọn người đại diện'),
                                  hintStyle: const TextStyle(
                                    color: AppColors.inkMuted,
                                    fontSize: 13.5,
                                  ),
                                  prefixIcon: const Icon(
                                    Icons.person_outline,
                                    color: AppColors.primary,
                                    size: 20,
                                  ),
                                  filled: true,
                                  fillColor: AppColors.surfaceSubtle,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: const BorderSide(
                                      color: AppColors.borderStrong,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: const BorderSide(
                                      color: AppColors.borderStrong,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: const BorderSide(
                                      color: AppColors.primary,
                                      width: 1.5,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Trường 3: Lược sử & Ghi chú từ đường
                              Text(
                                appTr('Lược Sử & Ghi Chú Từ Đường'),
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13.5,
                                  color: AppColors.ink,
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _descriptionController,
                                maxLines: 4,
                                maxLength: 1000,
                                decoration: InputDecoration(
                                  hintText: appTr(
                                    'Ghi chép nguồn gốc, xuất xứ, nhà thờ tổ, ngày giỗ hoặc chỉ dẫn cho con cháu...',
                                  ),
                                  hintStyle: const TextStyle(
                                    color: AppColors.inkMuted,
                                    fontSize: 13.5,
                                  ),
                                  filled: true,
                                  fillColor: AppColors.surfaceSubtle,
                                  contentPadding: const EdgeInsets.all(14),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: const BorderSide(
                                      color: AppColors.borderStrong,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: const BorderSide(
                                      color: AppColors.borderStrong,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: const BorderSide(
                                      color: AppColors.primary,
                                      width: 1.5,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 32),

                        // 4. Các nút hành động (Actions)
                        Row(
                          children: [
                            Expanded(
                              flex: 1,
                              child: OutlinedButton(
                                onPressed: branchState.isSaving
                                    ? null
                                    : () {
                                        if (context.canPop()) {
                                          context.pop();
                                        } else {
                                          context.go('/home');
                                        }
                                      },
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 14,
                                  ),
                                  side: const BorderSide(
                                    color: AppColors.borderStrong,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                child: Text(
                                  appTr('Hủy Bỏ'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: AppTypography.sans,
                                    color: AppColors.inkSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              flex: 2,
                              child: ElevatedButton(
                                onPressed: branchState.isSaving
                                    ? null
                                    : _handleSave,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 14,
                                  ),
                                  elevation: 1,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                child: branchState.isSaving
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.save_outlined,
                                            size: 18,
                                            color: Colors.white,
                                          ),
                                          SizedBox(width: 8),
                                          Flexible(
                                            child: Text(
                                              appTr('Lưu Thay Đổi Nhánh Gốc'),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontFamily: AppTypography.sans,
                                                color: Colors.white,
                                                fontSize: 14.5,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 36),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildMetadataRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final labelWidth = constraints.maxWidth < 400 ? 124.0 : 170.0;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: labelWidth,
                child: Text(
                  label,
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 12.5,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  value,
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
