import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/heritage_bronze_drum_background.dart';
import '../../../invitation/data/models/position_link_models.dart';
import '../../../invitation/data/repositories/position_link_repository_impl.dart';
import '../../../invitation/presentation/widgets/position_link_quick_claim_card.dart';
import '../../data/datasources/auth_remote_datasource.dart';
import '../../data/models/auth_models.dart';

import '../../../../core/l10n/app_translator.dart';

/// Extracts and normalizes an invite code from raw user input or a pasted invite URL.
/// Returns `null` when the input is a URL without a `code`/`inviteCode` parameter.
String? extractInviteCodeFromInput(String rawInput) {
  final trimmed = rawInput.trim();
  if (trimmed.isEmpty) return null;

  final lower = trimmed.toLowerCase();
  final looksLikeUrl =
      lower.startsWith('http://') ||
      lower.startsWith('https://') ||
      lower.contains('code=') ||
      lower.contains('invitecode=');

  if (looksLikeUrl) {
    final uri = Uri.tryParse(trimmed);
    if (uri != null) {
      final directCode =
          uri.queryParameters['code'] ?? uri.queryParameters['inviteCode'];
      if (directCode != null && directCode.trim().isNotEmpty) {
        return directCode.trim();
      }
      if (uri.fragment.isNotEmpty) {
        final fragmentUri = Uri.tryParse(uri.fragment);
        final fragmentCode =
            fragmentUri?.queryParameters['code'] ??
            fragmentUri?.queryParameters['inviteCode'];
        if (fragmentCode != null && fragmentCode.trim().isNotEmpty) {
          return fragmentCode.trim();
        }
      }
    }
    return null;
  }

  return trimmed;
}

final RegExp _validInviteCodePattern = RegExp(r'^[A-Za-z0-9_-]{4,64}$');

class InviteCodeScreen extends ConsumerStatefulWidget {
  final String? initialCode;

  const InviteCodeScreen({super.key, this.initialCode});

  @override
  ConsumerState<InviteCodeScreen> createState() => _InviteCodeScreenState();
}

class _InviteCodeScreenState extends ConsumerState<InviteCodeScreen> {
  late final TextEditingController _codeController;
  bool _isLoading = false;
  String? _errorMessage;
  InviteCodePreviewDto? _previewData;
  PositionLinkPreviewDto? _positionLinkPreview;

  @override
  void initState() {
    super.initState();
    _codeController = TextEditingController(text: widget.initialCode ?? '');
    if (_codeController.text.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkInviteCode());
    }
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _checkInviteCode() async {
    final rawInput = _codeController.text.trim();
    if (rawInput.isEmpty) {
      setState(() => _errorMessage = appTr('Vui lòng nhập mã thư mời gia tộc'));
      return;
    }

    final extractedCode = extractInviteCodeFromInput(rawInput);
    if (extractedCode == null) {
      setState(() {
        _isLoading = false;
        _previewData = null;
        _positionLinkPreview = null;
        _errorMessage = appTr(
          'Mã mời không hợp lệ. Vui lòng nhập mã mời hoặc dán liên kết mời có chứa mã (?code=...).',
        );
      });
      return;
    }

    if (!_validInviteCodePattern.hasMatch(extractedCode)) {
      setState(() {
        _isLoading = false;
        _previewData = null;
        _positionLinkPreview = null;
        _errorMessage = appTr(
          'Mã mời không hợp lệ. Mã mời chỉ gồm chữ cái, chữ số và dấu gạch ngang/gạch dưới.',
        );
      });
      return;
    }

    final code = extractedCode;
    if (_codeController.text.trim() != code) {
      _codeController.text = code;
      _codeController.selection = TextSelection.fromPosition(
        TextPosition(offset: code.length),
      );
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _previewData = null;
      _positionLinkPreview = null;
    });

    try {
      // 1. Check if this is a single-use PositionLinkCode (US-19)
      try {
        final positionRepo = ref.read(positionLinkRepositoryProvider);
        final posPreview = await positionRepo.getPositionLinkPreview(code);
        if (mounted) {
          setState(() {
            _positionLinkPreview = posPreview;
            _isLoading = false;
          });
          return;
        }
      } catch (_) {
        // Fall back to general clan invite lookup
      }

      // 2. Check GeneralClanInvite (US-17)
      final dataSource = ref.read(authRemoteDataSourceProvider);
      final preview = await dataSource.previewInvite(code);
      if (mounted) {
        setState(() {
          _previewData = preview;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = e.toString().replaceFirst('Exception: ', '');
        });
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
          appTr('Thư Mời Gia Tộc'),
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
          tooltip: appTr('Quay lại'),
          onPressed: () {
            if (Navigator.of(context).canPop()) {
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
            padding: const EdgeInsets.fromLTRB(20, kToolbarHeight + 12, 20, 20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Banner Header
                    Container(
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
                              Icon(
                                Icons.mark_email_read_outlined,
                                color: Color(0xFFE2AA36),
                                size: 26,
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  appTr('Nhập Mã Tham Gia Dòng Họ'),
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 8),
                          Text(
                            appTr(
                              'Mỗi gia tộc có một mã mời hoặc liên kết riêng do Trưởng tộc / Trưởng chi phát hành để tiếp nhận con cháu vào cây gia phả.',
                            ),
                            style: TextStyle(
                              color: Color(0xFFE5D5D0),
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Code input card
                    Card(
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
                            Text(
                              appTr('Mã Gia Tộc (Bắt buộc) *'),
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF2B1810),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              appTr(
                                'Nhập mã in trên Thư mời hoặc dán mã được chia sẻ qua Zalo/Tin nhắn.',
                              ),
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF7D6E66),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _codeController,
                                    textCapitalization:
                                        TextCapitalization.characters,
                                    decoration: InputDecoration(
                                      hintText: 'VD: NGUYEN-DAITON-2025',
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 14,
                                          ),
                                    ),
                                    onSubmitted: (_) => _checkInviteCode(),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                ElevatedButton(
                                  onPressed: _isLoading
                                      ? null
                                      : _checkInviteCode,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF7A1518),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 15,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: _isLoading
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : Text(appTr('Kiểm tra')),
                                ),
                              ],
                            ),
                            if (_errorMessage != null) ...[
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFDF2F2),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: const Color(0xFFF8B4B4),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.error_outline,
                                      color: Color(0xFF9B1C1C),
                                      size: 18,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _errorMessage!,
                                        style: const TextStyle(
                                          color: Color(0xFF9B1C1C),
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),

                    // 1. Position Link Quick Claim Card (US-19: Kích hoạt vị trí ngay không cần duyệt)
                    if (_positionLinkPreview != null) ...[
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: const Color(0xFF006E2A),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF006E2A).withAlpha(20),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.verified,
                                  color: Color(0xFF006E2A),
                                  size: 22,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    appTr(
                                      'Mã Vị Trí Hợp Lệ: Khớp ${_positionLinkPreview!.branchName}',
                                    ),
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF006E2A),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 20),
                            PositionLinkQuickClaimCard(
                              initialCode: _positionLinkPreview!.inviteCode,
                            ),
                          ],
                        ),
                      ),
                    ] else if (_previewData != null) ...[
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: const Color(0xFFD4A017),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFD4A017).withAlpha(30),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.verified,
                                  color: Color(0xFF0F766E),
                                  size: 22,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  appTr('Xác Nhận Thư Mời Hợp Lệ'),
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF0F766E),
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 20),
                            _infoRow(
                              appTr('Mã mời:'),
                              _previewData!.inviteCode,
                            ),
                            _infoRow(
                              appTr('Dòng họ tiếp nhận:'),
                              _previewData!.clanName ??
                                  _previewData!.clanId ??
                                  appTr('Gia tộc'),
                            ),
                            if (_previewData!.targetBranchName != null ||
                                _previewData!.targetBranchId != null)
                              _infoRow(
                                appTr('Chi tộc chỉ định:'),
                                _previewData!.targetBranchName ??
                                    _previewData!.targetBranchId!,
                              ),
                            _infoRow(
                              appTr('Hình thức:'),
                              _previewData!.inviteType == 'PositionLinkCode'
                                  ? appTr('Mã liên kết vị trí cá nhân')
                                  : appTr('Mã mời chung ghi danh vào phả hệ'),
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: () {
                                  if (_previewData!.inviteType ==
                                      'PositionLinkCode') {
                                    context.push(
                                      '/claim-position?code=${_previewData!.inviteCode}',
                                    );
                                    return;
                                  }
                                  context.push(
                                    '/register-member?inviteCode=${_previewData!.inviteCode}',
                                  );
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF7A1518),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      appTr('Tiếp Tục Ghi Danh Vào Gia Phả'),
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    SizedBox(width: 8),
                                    Icon(Icons.arrow_forward, size: 18),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: Color(0xFF6B584E)),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF2B1810),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
