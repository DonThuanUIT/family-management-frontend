import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/heritage_bronze_drum_background.dart';
import '../../data/datasources/auth_remote_datasource.dart';
import '../../data/models/auth_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/error_message_box.dart';
import '../widgets/email_otp_section.dart';

import '../../../../core/l10n/app_translator.dart';

class RegisterMemberScreen extends ConsumerStatefulWidget {
  final String? initialInviteCode;

  const RegisterMemberScreen({super.key, this.initialInviteCode});

  @override
  ConsumerState<RegisterMemberScreen> createState() =>
      _RegisterMemberScreenState();
}

class _RegisterMemberScreenState extends ConsumerState<RegisterMemberScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _inviteCodeController;
  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _emailOtpController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _generationController = TextEditingController(text: '1');
  final _proposedBranchNameController = TextEditingController();
  final _relationshipNoteController = TextEditingController();

  String? _gender;
  DateTime? _dateOfBirth;
  bool _obscurePassword = true;
  bool _agreedToTerms = true;
  bool _isEmailOtpVerified = false;

  bool _isInitLoading = false;
  String? _initError;
  bool _isSubmitting = false;

  InviteCodePreviewDto? _invitePreview;
  OnboardingBranchTreeNodeDto? _treeRoot;
  final List<_BranchOption> _flattenedBranches = [];

  ProposalType _proposalType = ProposalType.existingBranchLeaf;
  String? _selectedTargetBranchId;
  bool _isTargetBranchLocked = false;

  @override
  void initState() {
    super.initState();
    _inviteCodeController = TextEditingController(
      text: widget.initialInviteCode ?? '',
    );
    if (_inviteCodeController.text.trim().isNotEmpty) {
      _loadInviteAndTree();
    }
  }

  @override
  void dispose() {
    _inviteCodeController.dispose();
    _fullNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _emailOtpController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _generationController.dispose();
    _proposedBranchNameController.dispose();
    _relationshipNoteController.dispose();
    super.dispose();
  }

  Future<void> _loadInviteAndTree() async {
    final code = _inviteCodeController.text.trim();
    if (code.isEmpty) {
      return;
    }

    setState(() {
      _isInitLoading = true;
      _initError = null;
    });

    try {
      final dataSource = ref.read(authRemoteDataSourceProvider);
      final preview = await dataSource.previewInvite(code);
      final tree = await dataSource.getOnboardingBranchTree(code);

      _flattenedBranches.clear();
      _flattenTree(tree, 0);

      String? targetBranchId;
      bool isLocked = false;

      if (preview.targetBranchId != null &&
          preview.targetBranchId!.trim().isNotEmpty) {
        targetBranchId = preview.targetBranchId!.trim();
        isLocked = true;
      } else if (_flattenedBranches.isNotEmpty) {
        targetBranchId = _flattenedBranches.first.branchId;
      }

      final initialBranch = _flattenedBranches.firstWhere(
        (b) => b.branchId == targetBranchId,
        orElse: () => _flattenedBranches.isNotEmpty
            ? _flattenedBranches.first
            : _BranchOption(
                branchId: targetBranchId ?? '',
                branchName: preview.targetBranchName ?? appTr('Nhánh chính'),
                depth: 0,
                memberCount: 0,
              ),
      );

      final suggestedGen = _minAllowedGenerationFor(
        initialBranch,
        proposalType: _proposalType,
      );

      if (mounted) {
        setState(() {
          _invitePreview = preview;
          _treeRoot = tree;
          _selectedTargetBranchId = targetBranchId;
          _isTargetBranchLocked = isLocked;
          _generationController.text = suggestedGen.toString();
          _isInitLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isInitLoading = false;
          _initError = e.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  void _flattenTree(OnboardingBranchTreeNodeDto node, int depth) {
    _flattenedBranches.add(
      _BranchOption(
        branchId: node.branchId,
        branchName: node.branchName,
        generationLevel: node.generationLevel,
        representativeName: node.representativeName,
        memberCount: node.memberCount,
        depth: depth,
      ),
    );
    for (final child in node.children) {
      _flattenTree(child, depth + 1);
    }
  }

  String _formatDateVietnamese(DateTime dt) {
    return appTr('${dt.day} tháng ${dt.month}, ${dt.year}');
  }

  int _minAllowedGenerationFor(
    _BranchOption? branch, {
    required ProposalType proposalType,
  }) {
    if (branch == null || branch.generationLevel == null) return 1;
    final level = branch.generationLevel!;
    if (proposalType == ProposalType.newChildBranch) {
      return level + 1;
    }
    final hasRep =
        branch.representativeName != null &&
        branch.representativeName!.trim().isNotEmpty;
    return hasRep ? level + 1 : level;
  }

  int _currentMinAllowedGeneration() {
    if (_flattenedBranches.isEmpty) return 1;
    final currentId = _selectedTargetBranchId ?? _invitePreview?.targetBranchId;
    final branch = _flattenedBranches.firstWhere(
      (b) => b.branchId == currentId,
      orElse: () => _flattenedBranches.first,
    );
    return _minAllowedGenerationFor(branch, proposalType: _proposalType);
  }

  Future<void> _submitRegistration() async {
    if (_isSubmitting) return;

    if (!_formKey.currentState!.validate()) return;
    if (!_agreedToTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(appTr('Vui lòng đồng ý với quy ước dòng họ')),
          backgroundColor: Color(0xFF9B1C1C),
        ),
      );
      return;
    }

    final targetBranchId =
        _selectedTargetBranchId ??
        _invitePreview?.targetBranchId ??
        (_flattenedBranches.isNotEmpty
            ? _flattenedBranches.first.branchId
            : '');

    if (targetBranchId.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(appTr('Vui lòng chọn chi nhánh muốn gia nhập')),
          backgroundColor: Color(0xFF9B1C1C),
        ),
      );
      return;
    }

    final generation = int.tryParse(_generationController.text.trim());
    final minAllowedGen = _currentMinAllowedGeneration();
    if (generation == null || generation < minAllowedGen) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            minAllowedGen > 1
                ? appTr(
                    'Nhánh đã chọn yêu cầu đời thứ từ $minAllowedGen trở xuống',
                  )
                : appTr(
                    'Đời thứ đề xuất phải là số nguyên lớn hơn hoặc bằng 1',
                  ),
          ),
          backgroundColor: const Color(0xFF9B1C1C),
        ),
      );
      return;
    }

    if (_gender == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(appTr('Vui lòng chọn giới tính')),
          backgroundColor: Color(0xFF9B1C1C),
        ),
      );
      return;
    }

    if (_dateOfBirth == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(appTr('Vui lòng chọn ngày tháng năm sinh')),
          backgroundColor: Color(0xFF9B1C1C),
        ),
      );
      return;
    }

    if (!_isEmailOtpVerified) {
      await showWarningMessageBox(
        context: context,
        title: appTr('Chưa xác thực Email OTP'),
        message: appTr(
          'Vui lòng bấm "Gửi mã OTP" và xác nhận mã 6 chữ số gửi tới email trước khi gửi yêu cầu gia nhập.',
        ),
      );
      return;
    }

    final selectedGender = _gender!;
    final selectedDob = _dateOfBirth!;
    setState(() => _isSubmitting = true);

    final dobStr =
        "${selectedDob.year.toString().padLeft(4, '0')}-${selectedDob.month.toString().padLeft(2, '0')}-${selectedDob.day.toString().padLeft(2, '0')}";

    final request = RegisterMemberRequestDto(
      inviteCode: _inviteCodeController.text.trim(),
      fullName: _fullNameController.text.trim(),
      phoneNumber: _phoneController.text.trim(),
      password: _passwordController.text.trim(),
      gender: selectedGender,
      proposalType: _proposalType,
      targetBranchId: targetBranchId.trim(),
      proposedGeneration: generation,
      proposedNewBranchName: _proposalType == ProposalType.newChildBranch
          ? _proposedBranchNameController.text.trim()
          : null,
      relationshipNote: _relationshipNoteController.text.trim().isNotEmpty
          ? _relationshipNoteController.text.trim()
          : null,
      dateOfBirth: dobStr,
      email: _emailController.text.trim(),
      emailOtp: _emailOtpController.text.trim(),
    );

    try {
      final dataSource = ref.read(authRemoteDataSourceProvider);
      final response = await dataSource.registerMember(request);

      if (mounted) {
        context.push('/pending-approval', extra: response);
      }
    } catch (e) {
      if (mounted) {
        await showErrorMessageBox(
          context: context,
          title: appTr('Không thể gửi yêu cầu đăng ký'),
          error: e,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      backgroundColor: const Color(0xFFFAF6F0),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(
          appTr('Ghi Tên Vào Gia Phả'),
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF7A1518),
          ),
        ),
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF7A1518)),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/login');
            }
          },
        ),
      ),
      body: HeritageBronzeDrumBackground(
        opacity: isDesktop ? 0.20 : 0.18,
        alignment: Alignment.center,
        desktopMaxSize: 1380.0,
        useMaxDimension: isDesktop,
        offset: Offset.zero,
        backgroundColor: const Color(0xFFFAF6F0),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, kToolbarHeight + 8, 20, 20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 540),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeaderCard(),
                      if (_invitePreview?.inviteType == 'PositionLinkCode') ...[
                        const SizedBox(height: 12),
                        _buildPositionLinkInstantBanner(),
                      ],
                      if (_isInitLoading) ...[
                        const SizedBox(height: 8),
                        const LinearProgressIndicator(
                          color: Color(0xFF7A1518),
                          backgroundColor: Color(0xFFFAF6F0),
                        ),
                      ],
                      if (_initError != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFDE8E8),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFF8B4B4)),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.info_outline,
                                color: Color(0xFF9B1C1C),
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _initError!,
                                  style: const TextStyle(
                                    color: Color(0xFF9B1C1C),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      _buildPlacementCard(),
                      const SizedBox(height: 18),
                      _buildPersonalInfoCard(),
                      const SizedBox(height: 14),
                      _buildCommitmentAndSubmit(),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderCard() {
    final clanDisplayName =
        _invitePreview?.clanName ??
        _treeRoot?.clanName ??
        _invitePreview?.clanId ??
        appTr('Gia Tộc');

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF7A1518),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7A1518).withAlpha(50),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF5A0E10),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.auto_stories,
                      color: Color(0xFFE2AA36),
                      size: 16,
                    ),
                    SizedBox(width: 6),
                    Text(
                      appTr('HỒ SƠ GIA NHẬP GIA PHẢ'),
                      style: TextStyle(
                        color: Color(0xFFE2AA36),
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              if (_inviteCodeController.text.trim().isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F766E).withAlpha(200),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.check_circle,
                        color: Colors.white,
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _inviteCodeController.text.trim(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            clanDisplayName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            appTr('Gắn kết thế hệ • Giữ gìn truyền thống dòng họ'),
            style: TextStyle(color: Color(0xFFE5D5D0), fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildPositionLinkInstantBanner() {
    final code = _inviteCodeController.text.trim();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF3FBF5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFF006E2A).withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF006E2A).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.verified,
                  color: Color(0xFF006E2A),
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  appTr('Mã liên kết vị trí cá nhân đã xác thực'),
                  style: TextStyle(
                    color: Color(0xFF006E2A),
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            appTr(
              'Mã này đã được gán sẵn tên và vị trí phả hệ. Bạn có thể kích hoạt tài khoản trực tiếp ngay lập tức mà không cần gửi đơn chờ Trưởng tộc phê duyệt.',
            ),
            style: TextStyle(
              color: Color(0xFF2C241E),
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                context.go('/claim-position?code=$code');
              },
              icon: const Icon(Icons.bolt, size: 18),
              label: Text(appTr('Kích hoạt vị trí ngay tức thì')),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF006E2A),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlacementCard() {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE8DFD8)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.account_tree_outlined,
                  color: Color(0xFF7A1518),
                  size: 20,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    appTr('Vị trí trong gia phả'),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2B1810),
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 20),

            // Mã mời input
            Text(
              appTr('Mã Gia Tộc (Bắt buộc) *'),
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _inviteCodeController,
              readOnly: true,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
              ),
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFFF9F6F0),
                hintText: appTr('Nhập mã mời'),
                suffixIcon: const Icon(
                  Icons.lock_outline,
                  size: 18,
                  color: Color(0xFF7D6E66),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              validator: (v) => v == null || v.trim().isEmpty
                  ? appTr('Vui lòng có mã gia tộc')
                  : null,
            ),
            const SizedBox(height: 14),

            if (_isTargetBranchLocked) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8E7),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2AA36)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.lock_outline,
                      color: Color(0xFF8B6B23),
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            appTr('Chi nhánh được chỉ định theo mã mời:'),
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF8B6B23),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _invitePreview?.targetBranchName ??
                                _selectedTargetBranchId ??
                                appTr('Chi nhánh cố định'),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF2B1810),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ] else ...[
              // Proposal type tab
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F1EB),
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.all(4),
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            _proposalType = ProposalType.existingBranchLeaf;
                            _generationController.text =
                                _currentMinAllowedGeneration().toString();
                          });
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color:
                                _proposalType == ProposalType.existingBranchLeaf
                                ? const Color(0xFF7A1518)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Center(
                            child: Text(
                              appTr('Nhánh hiện có'),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color:
                                    _proposalType ==
                                        ProposalType.existingBranchLeaf
                                    ? Colors.white
                                    : const Color(0xFF6B584E),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            _proposalType = ProposalType.newChildBranch;
                            _generationController.text =
                                _currentMinAllowedGeneration().toString();
                          });
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: _proposalType == ProposalType.newChildBranch
                                ? const Color(0xFF7A1518)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Center(
                            child: Text(
                              appTr('Đề xuất nhánh mới'),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color:
                                    _proposalType == ProposalType.newChildBranch
                                    ? Colors.white
                                    : const Color(0xFF6B584E),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              Text(
                _proposalType == ProposalType.existingBranchLeaf
                    ? appTr('Chọn chi nhánh muốn gia nhập *')
                    : appTr('Chọn chi nhánh cha trực thuộc *'),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),

              if (_flattenedBranches.isNotEmpty) ...[
                DropdownButtonFormField<String>(
                  menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
                  borderRadius: AppTheme.dropdownBorderRadius,
                  dropdownColor: AppColors.surface,
                  style: AppTheme.dropdownTextStyle,
                  icon: AppTheme.dropdownIcon,
                  initialValue: _selectedTargetBranchId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: const Color(0xFFF9F6F0),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                  ),
                  items: _flattenedBranches.map((b) {
                    final indent = '　' * b.depth;
                    final prefix = b.depth > 0 ? '└ ' : '';
                    final rep =
                        (b.representativeName != null &&
                            b.representativeName!.isNotEmpty)
                        ? ' (${b.representativeName})'
                        : '';
                    return DropdownMenuItem<String>(
                      value: b.branchId,
                      child: Text(
                        '$indent$prefix${b.branchName}$rep',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: b.depth == 0
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: const Color(0xFF2B1810),
                        ),
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _selectedTargetBranchId = val;
                        final branch = _flattenedBranches.firstWhere(
                          (b) => b.branchId == val,
                          orElse: () => _flattenedBranches.first,
                        );
                        final nextMin = _minAllowedGenerationFor(
                          branch,
                          proposalType: _proposalType,
                        );
                        _generationController.text = nextMin.toString();
                      });
                    }
                  },
                ),
              ] else ...[
                TextFormField(
                  initialValue: _selectedTargetBranchId ?? appTr('Nhánh chính'),
                  decoration: InputDecoration(
                    hintText: appTr('Nhập tên hoặc mã chi nhánh'),
                    filled: true,
                    fillColor: const Color(0xFFF9F6F0),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onChanged: (val) => _selectedTargetBranchId = val,
                ),
              ],
              const SizedBox(height: 14),

              if (_proposalType == ProposalType.newChildBranch) ...[
                Text(
                  appTr('Tên chi nhánh mới đề xuất *'),
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _proposedBranchNameController,
                  decoration: InputDecoration(
                    hintText: appTr('VD: Chi 3 - Nhánh Giáp Ất'),
                    prefixIcon: const Icon(Icons.add_business_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  validator: (v) {
                    if (_proposalType == ProposalType.newChildBranch &&
                        (v == null || v.trim().isEmpty)) {
                      return appTr('Vui lòng nhập tên chi nhánh mới đề xuất');
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
              ],
            ],

            // Đời thứ đề xuất
            Text(
              appTr('Đời thứ đề xuất (Thế hệ trong gia phả) *'),
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _generationController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                hintText: 'VD: 5',
                prefixIcon: const Icon(Icons.format_list_numbered),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return appTr('Vui lòng nhập đời thứ đề xuất');
                }
                final num = int.tryParse(v.trim());
                final minGen = _currentMinAllowedGeneration();
                if (num == null || num < 1) {
                  return appTr('Đời thứ phải lớn hơn hoặc bằng 1');
                }
                if (num < minGen) {
                  return appTr('Nhánh này yêu cầu từ Đời $minGen trở xuống');
                }
                return null;
              },
            ),
            const SizedBox(height: 14),

            // Ghi chú mối quan hệ
            Text(
              appTr('Ghi chú mối quan hệ / Nguồn gốc (tùy chọn)'),
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _relationshipNoteController,
              maxLines: 2,
              decoration: InputDecoration(
                hintText: appTr(
                  'VD: Con trai thứ 2 của ông Lê Văn Nam, thuộc dòng dõi cụ Lê Hữu Hưng...',
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPersonalInfoCard() {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE8DFD8)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.person_add_alt_1,
                  color: Color(0xFF7A1518),
                  size: 20,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    appTr('Thông Tin Thành Viên & Tài Khoản'),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2B1810),
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 22),

            // Họ và tên khai sinh *
            Text(
              appTr('Họ và tên khai sinh *'),
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _fullNameController,
              decoration: InputDecoration(
                hintText: appTr('VD: Nguyễn Thị Mai Anh'),
                prefixIcon: const Icon(Icons.person_outline),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              validator: (v) => v == null || v.trim().isEmpty
                  ? appTr('Vui lòng nhập họ và tên')
                  : null,
            ),
            const SizedBox(height: 14),

            // Số điện thoại liên lạc *
            Text(
              appTr('Số điện thoại liên lạc *'),
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                hintText: 'VD: 0912345678',
                prefixIcon: const Icon(Icons.phone_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return appTr('Vui lòng nhập số điện thoại');
                }
                final cleaned = v.trim();
                final phoneRegex = RegExp(r'^(0|\+84)[0-9]{9,10}$');
                if (!phoneRegex.hasMatch(cleaned)) {
                  return appTr(
                    'Số điện thoại không đúng định dạng (VD: 0912345678)',
                  );
                }
                return null;
              },
            ),
            const SizedBox(height: 14),

            // Giới tính
            Text(
              appTr('Giới tính *'),
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _buildGenderButton('Male', 'Nam', Icons.male),
                const SizedBox(width: 10),
                _buildGenderButton('Female', appTr('Nữ'), Icons.female),
                const SizedBox(width: 10),
                _buildGenderButton('Other', appTr('Khác'), Icons.transgender),
              ],
            ),
            const SizedBox(height: 14),

            // Ngày tháng năm sinh (Dương lịch) *
            Text(
              appTr('Ngày tháng năm sinh (Dương lịch) *'),
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            InkWell(
              onTap: () async {
                final now = DateTime.now();
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _dateOfBirth ?? DateTime(now.year - 25, 1, 1),
                  firstDate: DateTime(1900),
                  lastDate: now,
                );
                if (picked != null) {
                  setState(() => _dateOfBirth = picked);
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F1EB),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE8DFD8)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      color: Color(0xFF7A1518),
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _dateOfBirth != null
                            ? _formatDateVietnamese(_dateOfBirth!)
                            : appTr('Chọn ngày tháng năm sinh'),
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: _dateOfBirth != null
                              ? FontWeight.w600
                              : FontWeight.normal,
                          color: _dateOfBirth != null
                              ? const Color(0xFF2B1810)
                              : const Color(0xFF7D6E66),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Email *
            Text(
              appTr('Email xác thực & nhận tin dòng họ *'),
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                hintText: 'VD: maianh@domain.com',
                prefixIcon: const Icon(Icons.email_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              validator: (v) {
                final val = v?.trim() ?? '';
                if (val.isEmpty)
                  return appTr('Vui lòng nhập email để nhận mã OTP');
                if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(val)) {
                  return appTr('Địa chỉ email không đúng định dạng');
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            EmailOtpVerificationSection(
              emailController: _emailController,
              otpController: _emailOtpController,
              purpose: 'REGISTER_MEMBER',
              isVerified: _isEmailOtpVerified,
              onVerifiedChanged: (verified) =>
                  setState(() => _isEmailOtpVerified = verified),
            ),
            const SizedBox(height: 14),

            // Mật khẩu bảo vệ tài khoản *
            Text(
              appTr('Mật khẩu bảo vệ tài khoản *'),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF7A1518),
              ),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                hintText: appTr('Tối thiểu 6 ký tự để đăng nhập sau này'),
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return appTr('Vui lòng nhập mật khẩu');
                }
                if (v.trim().length < 6 || v.trim().length > 50) {
                  return appTr('Mật khẩu phải từ 6 đến 50 ký tự');
                }
                return null;
              },
            ),
            const SizedBox(height: 14),

            // Nhập lại mật khẩu *
            Text(
              appTr('Nhập lại mật khẩu *'),
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _confirmPasswordController,
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                hintText: appTr('Nhập lại chính xác mật khẩu trên'),
                prefixIcon: const Icon(Icons.lock_outline),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              validator: (v) {
                if (v != _passwordController.text) {
                  return appTr('Mật khẩu nhập lại không khớp');
                }
                return null;
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGenderButton(String value, String label, IconData icon) {
    final isSelected = _gender == value;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _gender = value),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? const Color(0xFF7A1518)
                : const Color(0xFFF7F1EB),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: isSelected ? Colors.white : const Color(0xFF2B1810),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: isSelected ? Colors.white : const Color(0xFF2B1810),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCommitmentAndSubmit() {
    return Column(
      children: [
        Material(
          type: MaterialType.transparency,
          child: CheckboxListTile(
            value: _agreedToTerms,
            activeColor: const Color(0xFF7A1518),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(
              appTr(
                'Tôi cam kết thông tin khai báo là chính xác và đồng ý tuân thủ quy ước dòng họ.',
              ),
              style: TextStyle(fontSize: 12.5),
            ),
            onChanged: (val) => setState(() => _agreedToTerms = val ?? true),
          ),
        ),
        const SizedBox(height: 12),
        ElevatedButton.icon(
          onPressed: _isSubmitting ? null : _submitRegistration,
          icon: _isSubmitting
              ? const SizedBox.shrink()
              : const Icon(Icons.how_to_reg, color: Colors.white),
          label: _isSubmitting
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(width: 12),
                    Text(
                      appTr('Đang gửi hồ sơ gia nhập...'),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                )
              : Text(
                  appTr('Hoàn tất đăng ký & Vào dòng họ'),
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF7A1518),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            minimumSize: const Size(double.infinity, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            elevation: 2,
          ),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.shield_outlined, size: 16, color: Color(0xFFD4A017)),
            SizedBox(width: 6),
            Flexible(
              child: Text(
                appTr(
                  'Quyền bảo vệ danh dự & sự minh bạch của dòng họ được đảm bảo.',
                ),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Color(0xFF7D6E66)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _BranchOption {
  final String branchId;
  final String branchName;
  final int? generationLevel;
  final String? representativeName;
  final int memberCount;
  final int depth;

  const _BranchOption({
    required this.branchId,
    required this.branchName,
    this.generationLevel,
    this.representativeName,
    required this.memberCount,
    required this.depth,
  });
}
