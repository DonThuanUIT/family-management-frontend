import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/security/rbac_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/vnd_amount_input.dart';
import '../../../../core/widgets/error_message_box.dart';
import '../../../../core/widgets/heritage_card.dart';
import '../../../../core/widgets/heritage_page_header.dart';
import '../../../../core/widgets/heritage_shell_scope.dart';
import '../../../../core/widgets/heritage_status_badge.dart';
import '../../../auth/presentation/providers/auth_state_provider.dart';
import '../../../event/presentation/providers/event_providers.dart';
import '../../../genealogy/data/models/branch_models.dart';
import '../../../genealogy/presentation/providers/genealogy_providers.dart';
import '../../../shared/presentation/widgets/heritage_nav_bar.dart';
import '../../data/models/contribution_models.dart';
import '../../data/repositories/contribution_repository_impl.dart';
import '../providers/active_vietqr_payment_provider.dart';
import '../providers/contribution_ui_provider.dart';
import '../widgets/electronic_receipt_dialog.dart';

import '../../../../core/l10n/app_translator.dart';

/// Hình thức đóng góp trực tuyến
enum ContributionScope { individual, jointGroup }

/// Trạng thái của từng dòng thành viên khi đóng góp theo Hộ gia đình / Nhóm con cháu
class AllocationItemState {
  String? memberId;
  String? memberName;
  String? generation;
  final TextEditingController amountController;

  AllocationItemState({
    this.memberId,
    this.memberName,
    this.generation,
    String initialAmount = '',
  }) : amountController = TextEditingController(text: initialAmount);

  double get amount =>
      double.tryParse(
        amountController.text.replaceAll(RegExp(r'[^0-9]'), ''),
      ) ??
      0.0;

  void dispose() {
    amountController.dispose();
  }
}

/// Màn hình 'Đóng góp trực tuyến' cho con cháu ở xa (US-53, Task #187).
/// Hỗ trợ cả Đóng góp cá nhân (đơn lẻ) & Đóng góp theo Hộ Gia Đình / Nhóm Con Cháu.
/// Nhập số tiền -> hiển thị mã VietQR quét trực tiếp bằng App Ngân hàng -> nhận phiếu thu điện tử tự động.
/// Nối 100% Backend REST API (POST /api/v1/contributions/vietqr/generate & POST /api/v1/contributions/vietqr/webhook).
class OnlineContributionScreen extends ConsumerStatefulWidget {
  final String? initialEventId;

  const OnlineContributionScreen({super.key, this.initialEventId});

  @override
  ConsumerState<OnlineContributionScreen> createState() =>
      _OnlineContributionScreenState();
}

class _OnlineContributionScreenState
    extends ConsumerState<OnlineContributionScreen> {
  final _amountCtrl = TextEditingController(text: '500000');
  final _noteCtrl = TextEditingController();
  final _currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');

  late String _selectedEventId;
  bool _isGenerating = false;
  String? _errorMessage;

  ContributionScope _scope = ContributionScope.individual;
  final List<AllocationItemState> _groupAllocations = [];

  VietQrResponseDto? get _generatedQr =>
      ref.read(activeVietQrPaymentProvider).activeQr;

  List<MemberAllocationDto> get _committedAllocations =>
      ref.read(activeVietQrPaymentProvider).committedAllocations;

  double get _totalGroupAmount =>
      _groupAllocations.fold(0.0, (sum, item) => sum + item.amount);

  double get _currentPreviewAmount {
    if (_scope == ContributionScope.jointGroup) {
      return _totalGroupAmount;
    }
    return double.tryParse(
          _amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
        ) ??
        0;
  }

  final List<double> _presetAmounts = [
    200000,
    500000,
    1000000,
    2000000,
    5000000,
    10000000,
  ];

  @override
  void initState() {
    super.initState();
    _selectedEventId = widget.initialEventId ?? '';
    Future.microtask(() {
      if (!mounted) return;
      ref.read(eventListProvider.notifier).loadEvents();
      final pendingReceipt = ref
          .read(activeVietQrPaymentProvider)
          .completedReceipt;
      if (pendingReceipt != null) {
        _presentCompletedReceipt(pendingReceipt);
      }
    });
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    for (final item in _groupAllocations) {
      item.dispose();
    }
    super.dispose();
  }

  Future<void> _presentCompletedReceipt(ElectronicReceiptDto receipt) async {
    ref.read(activeVietQrPaymentProvider.notifier).consumeCompletedReceipt();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (_) => ElectronicReceiptDialog(cashReceipt: receipt),
    );
  }

  void _initializeDefaultGroupAllocations(List<BranchMemberItem> members) {
    if (_groupAllocations.isNotEmpty) return;

    final authState = ref.read(authStateProvider);
    final session = ref.read(dualRbacSessionProvider);
    final userMemberId =
        (authState.user?.memberId != null &&
            authState.user!.memberId!.isNotEmpty)
        ? authState.user!.memberId!
        : session.memberId;

    BranchMemberItem? primaryMember;
    if (members.isNotEmpty) {
      primaryMember = members.firstWhere(
        (m) => m.memberId == userMemberId,
        orElse: () => members.first,
      );
    }

    if (primaryMember != null) {
      _groupAllocations.add(
        AllocationItemState(
          memberId: primaryMember.memberId,
          memberName: primaryMember.fullName,
          generation: primaryMember.roleInBranch,
          initialAmount: '500000',
        ),
      );
    }

    // Thêm ô thứ 2 cho thành viên tiếp theo trong gia đình nếu có
    final remaining = members
        .where((m) => m.memberId != primaryMember?.memberId)
        .toList();
    if (remaining.isNotEmpty) {
      final secondMember = remaining.first;
      _groupAllocations.add(
        AllocationItemState(
          memberId: secondMember.memberId,
          memberName: secondMember.fullName,
          generation: secondMember.roleInBranch,
          initialAmount: '500000',
        ),
      );
    } else {
      _groupAllocations.add(AllocationItemState(initialAmount: '500000'));
    }
  }

  void _addGroupAllocationRow(List<BranchMemberItem> members) {
    final selectedIds = _groupAllocations
        .map((a) => a.memberId)
        .whereType<String>()
        .toSet();
    final candidate = members.firstWhere(
      (m) => !selectedIds.contains(m.memberId),
      orElse: () => members.isNotEmpty
          ? members.first
          : const BranchMemberItem(
              memberId: '',
              fullName: '',
              generation: 1,
              roleInBranch: '',
            ),
    );

    setState(() {
      _groupAllocations.add(
        AllocationItemState(
          memberId: candidate.memberId.isNotEmpty ? candidate.memberId : null,
          memberName: candidate.fullName.isNotEmpty ? candidate.fullName : null,
          generation: candidate.roleInBranch.isNotEmpty
              ? candidate.roleInBranch
              : null,
          initialAmount: '500000',
        ),
      );
    });
  }

  void _removeGroupAllocationRow(int index) {
    if (_groupAllocations.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            appTr('Cần ít nhất 1 thành viên trong danh sách đóng góp nhóm.'),
          ),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }
    setState(() {
      final removed = _groupAllocations.removeAt(index);
      removed.dispose();
    });
  }

  Future<void> _handleGenerateQr(String eventId) async {
    double totalAmount = 0;
    List<MemberAllocationDto> allocationsToCommit = [];

    if (_scope == ContributionScope.individual) {
      totalAmount =
          double.tryParse(_amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ??
          0;
      if (totalAmount < 1000) {
        setState(
          () =>
              _errorMessage = appTr('Số tiền đóng góp tối thiểu là 1,000 VNĐ'),
        );
        return;
      }
      allocationsToCommit = [];
    } else {
      if (_groupAllocations.isEmpty) {
        setState(
          () => _errorMessage = appTr(
            'Vui lòng thêm ít nhất một thành viên trong nhóm đóng góp',
          ),
        );
        return;
      }

      final Set<String> seenIds = {};
      for (int i = 0; i < _groupAllocations.length; i++) {
        final item = _groupAllocations[i];
        if (item.memberId == null || item.memberId!.trim().isEmpty) {
          setState(
            () => _errorMessage = appTr(
              'Vui lòng chọn thành viên cho dòng thứ ${i + 1}',
            ),
          );
          return;
        }
        if (item.amount < 1000) {
          setState(
            () => _errorMessage = appTr(
              'Số tiền cho ${item.memberName ?? "thành viên"} phải từ 1,000 VNĐ trở lên',
            ),
          );
          return;
        }
        if (seenIds.contains(item.memberId)) {
          setState(
            () => _errorMessage = appTr(
              'Thành viên "${item.memberName}" bị trùng lặp. Mỗi thành viên chỉ chọn 1 lần.',
            ),
          );
          return;
        }
        seenIds.add(item.memberId!);
      }

      totalAmount = _totalGroupAmount;
      if (totalAmount < 1000) {
        setState(
          () => _errorMessage = appTr(
            'Tổng số tiền đóng góp tối thiểu là 1,000 VNĐ',
          ),
        );
        return;
      }

      allocationsToCommit = _groupAllocations.map((item) {
        final pct = totalAmount > 0 ? (item.amount / totalAmount * 100) : 0.0;
        return MemberAllocationDto(
          memberId: item.memberId!,
          memberName: item.memberName ?? item.memberId!,
          generation: item.generation ?? appTr('Thành viên'),
          amount: item.amount,
          percentage: pct,
        );
      }).toList();
    }

    setState(() {
      _isGenerating = true;
      _errorMessage = null;
    });

    try {
      final authState = ref.read(authStateProvider);
      final session = ref.read(dualRbacSessionProvider);
      final userMemberId = authState.user?.memberId;
      String memberId = (userMemberId != null && userMemberId.isNotEmpty)
          ? userMemberId
          : session.memberId;

      if (memberId.isEmpty && allocationsToCommit.isNotEmpty) {
        memberId = allocationsToCommit.first.memberId;
      }

      final repo = ref.read(contributionRepositoryProvider);
      final qrResponse = await repo.generateVietQr(
        GenerateVietQrRequestDto(
          eventId: eventId,
          memberId: memberId.isNotEmpty ? memberId : null,
          amount: totalAmount,
          allocations: allocationsToCommit,
          note: _noteCtrl.text.trim().isNotEmpty ? _noteCtrl.text.trim() : null,
        ),
      );

      if (qrResponse.paymentId.isEmpty) {
        throw StateError(appTr('Máy chủ chưa trả về mã lượt VietQR.'));
      }
      if (mounted) {
        ref
            .read(activeVietQrPaymentProvider.notifier)
            .startSession(qrResponse, allocationsToCommit);
        setState(() {
          _isGenerating = false;
        });
      }
    } catch (e) {
      if (mounted) {
        final message = formatErrorMessage(e);
        setState(() {
          _errorMessage = message;
          _isGenerating = false;
        });
        await showErrorMessageBox(
          context: context,
          title: appTr('Không thể tạo mã VietQR'),
          error: message,
        );
      }
    }
  }

  void _copyToClipboard(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(appTr('Đã sao chép $label: $text')),
        backgroundColor: AppColors.emerald,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  /// Xây dựng chuỗi VietQR EMVCo tiêu chuẩn Napas 247 cho ứng dụng ngân hàng quét trực tiếp
  String _buildVietQrPayload(VietQrResponseDto qr) {
    final cleanBin = qr.bankBin.replaceAll(RegExp(r'[^0-9]'), '');
    final cleanAccount = qr.accountNumber.replaceAll(RegExp(r'\s+'), '');
    if (cleanBin.length != 6 || cleanAccount.isEmpty) {
      return qr.qrPayload.isNotEmpty ? qr.qrPayload : qr.qrCodeUrl;
    }

    String tlv(String tag, String value) {
      final byteLen = utf8.encode(value).length;
      final len = byteLen.toString().padLeft(2, '0');
      return '$tag$len$value';
    }

    String calcCrc16(String str) {
      final bytes = utf8.encode(str);
      int crc = 0xFFFF;
      for (final b in bytes) {
        crc ^= (b << 8);
        for (int j = 0; j < 8; j++) {
          if ((crc & 0x8000) != 0) {
            crc = ((crc << 1) ^ 0x1021) & 0xFFFF;
          } else {
            crc = (crc << 1) & 0xFFFF;
          }
        }
      }
      return crc.toRadixString(16).toUpperCase().padLeft(4, '0');
    }

    final amountInt = qr.amount.round();
    final f00 = tlv('00', '01');
    final f01 = tlv('01', amountInt > 0 ? '12' : '11');

    // Tag 38: Thông tin ngân hàng thụ hưởng (Napas 247 VietQR)
    final guid = tlv('00', 'A000000727');
    final beneficiary = tlv('00', cleanBin) + tlv('01', cleanAccount);
    final sub38_01 = tlv('01', beneficiary);
    final serviceCode = tlv('02', 'QRIBFTTA');
    final f38 = tlv('38', guid + sub38_01 + serviceCode);

    final f53 = tlv('53', '704'); // VND
    final f54 = amountInt > 0 ? tlv('54', amountInt.toString()) : '';
    final f58 = tlv('58', 'VN');

    // Tag 62: Nội dung chuyển khoản (ASCII không dấu)
    final cleanContent = qr.transferContent.trim();
    final f62 = cleanContent.isNotEmpty
        ? tlv('62', tlv('08', cleanContent))
        : '';

    final rawWithoutCrc =
        '$f00$f01$f38$f53$f54$f58$f62'
        '6304';
    final crc = calcCrc16(rawWithoutCrc);
    return '$rawWithoutCrc$crc';
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<ActiveVietQrPaymentState>(activeVietQrPaymentProvider, (
      prev,
      next,
    ) {
      if (next.completedReceipt != null &&
          next.completedReceipt != prev?.completedReceipt) {
        _presentCompletedReceipt(next.completedReceipt!);
      }
    });
    final activePayment = ref.watch(activeVietQrPaymentProvider);
    final membersAsync = ref.watch(genealogyMemberListProvider);
    final memberList = membersAsync.value ?? const <BranchMemberItem>[];

    final eventState = ref.watch(eventListProvider);
    final events = eventState.events
        .where(
          (event) =>
              event.status == 'Ongoing' || event.status == 'RegistrationOpen',
        )
        .toList();

    final bankingAsync = ref.watch(clanBankingInfoProvider);

    return Scaffold(
      backgroundColor: HeritageShellScope.scaffoldBackgroundColor(context),
      appBar: HeritageShellScope.appBarOrNull(
        context,
        const HeritageNavBar(currentRoute: '/contributions/online'),
      ),
      bottomNavigationBar: const HeritageBottomNavBar(
        currentRoute: '/contributions/online',
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isDesktop = constraints.maxWidth >= 920;
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              isDesktop ? AppSpacing.lg : AppSpacing.md,
              20,
              isDesktop ? AppSpacing.lg : AppSpacing.md,
              isDesktop ? 40 : 100,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    HeritagePageHeader(
                      title: appTr('Đóng Góp Trực Tuyến Qua VietQR'),
                      subtitle: appTr(
                        'Hỗ trợ đóng góp đơn lẻ hoặc theo Hộ gia đình / Nhóm con cháu & nhận phiếu thu điện tử',
                      ),
                      badges: [
                        HeritageStatusBadge(
                          label: 'VietQR · Napas 247',
                          tone: HeritageBadgeTone.primary,
                          icon: Icons.qr_code_2,
                        ),
                        HeritageStatusBadge(
                          label: appTr('Khớp sổ tự động'),
                          tone: HeritageBadgeTone.emerald,
                          icon: Icons.verified_outlined,
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    if (activePayment.activeQr == null) ...[
                      if (bankingAsync.hasError)
                        Text(
                          appTr(
                            'Không thể lấy cấu hình ngân hàng. ${formatErrorMessage(bankingAsync.error)}',
                          ),
                        ),
                      if (events.isEmpty && !eventState.isLoading)
                        Text(
                          eventState.errorMessage ??
                              appTr('Hiện chưa có sự kiện mở đóng góp.'),
                        ),
                      if (!isDesktop) ...[_buildClanBankingStrip(bankingAsync)],
                      if (isDesktop)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 7,
                              child: _buildContributionConfigColumn(
                                events: events,
                                canGenerate: bankingAsync.hasValue,
                                memberList: memberList,
                              ),
                            ),
                            const SizedBox(width: 20),
                            Expanded(
                              flex: 5,
                              child: _buildPreGeneratePreviewCard(bankingAsync),
                            ),
                          ],
                        )
                      else ...[
                        _buildContributionConfigColumn(
                          events: events,
                          canGenerate: bankingAsync.hasValue,
                          memberList: memberList,
                        ),
                        const SizedBox(height: 18),
                        _buildPreGeneratePreviewCard(bankingAsync),
                      ],
                    ] else ...[
                      if (isDesktop)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 6,
                              child: _buildGeneratedQrFrameCard(),
                            ),
                            const SizedBox(width: 20),
                            Expanded(
                              flex: 6,
                              child: _buildGeneratedDetailsColumn(),
                            ),
                          ],
                        )
                      else ...[
                        _buildGeneratedQrFrameCard(),
                        const SizedBox(height: 16),
                        _buildGeneratedDetailsColumn(),
                      ],
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildClanBankingStrip(AsyncValue<ClanBankingInfoDto> bankingAsync) {
    return bankingAsync.when(
      data: (banking) => Container(
        margin: const EdgeInsets.only(bottom: 16),
        child: HeritageCard(
          padding: const EdgeInsets.all(16),
          backgroundColor: AppColors.goldSoft,
          borderColor: AppColors.gold.withValues(alpha: 0.45),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.gold.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.account_balance,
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
                      appTr(
                        'TÀI KHOẢN QUỸ DÒNG HỌ TIẾP NHẬN: ${banking.clanName ?? 'Gia tộc'}',
                      ),
                      style: const TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      appTr(
                        '${banking.bankName ?? 'Ngân hàng'} • STK: ${banking.bankAccountNumber} • Chủ TK: ${banking.bankAccountName}',
                      ),
                      style: const TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
    );
  }

  Widget _buildContributionConfigColumn({
    required List<dynamic> events,
    required bool canGenerate,
    required List<BranchMemberItem> memberList,
  }) {
    final currentAmount = _currentPreviewAmount;
    final selectedEventValue = events.any((e) => e.eventId == _selectedEventId)
        ? _selectedEventId
        : (events.isNotEmpty ? events.first.eventId as String : null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Bộ chọn sự kiện đang diễn ra
        HeritageCard(
          padding: const EdgeInsets.all(18),
          borderColor: AppColors.gold,
          topAccentColor: AppColors.gold,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        child: const Icon(
                          Icons.festival,
                          color: AppColors.primary,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          appTr('SỰ KIỆN / LỄ GIỖ TIẾP NHẬN CÔNG ĐỨC'),
                          style: TextStyle(
                            fontFamily: AppTypography.sans,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (selectedEventValue != null)
                    HeritageStatusBadge(
                      label: appTr('Sự kiện đang diễn ra'),
                      tone: HeritageBadgeTone.emerald,
                      icon: Icons.bolt,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: ValueKey('online_event_$selectedEventValue'),
                initialValue: selectedEventValue,
                isExpanded: true,
                menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
                borderRadius: AppTheme.dropdownBorderRadius,
                dropdownColor: AppColors.surface,
                style: AppTheme.dropdownTextStyle,
                icon: AppTheme.dropdownIcon,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AppColors.surfaceSubtle,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  prefixIcon: const Icon(
                    Icons.event_available,
                    color: AppColors.primary,
                  ),
                ),
                items: events.map((ev) {
                  final isOngoing =
                      ev.status == 'Ongoing' || ev.status == 'RegistrationOpen';
                  return DropdownMenuItem<String>(
                    value: ev.eventId as String,
                    child: Text(
                      appTr(
                        '${ev.eventName}${isOngoing ? '  [ĐANG DIỄN RA]' : ''}',
                      ),
                      style: TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 13.5,
                        fontWeight: isOngoing
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: isOngoing ? AppColors.primary : AppColors.ink,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),
                onChanged: (newVal) {
                  if (newVal != null && newVal != _selectedEventId) {
                    setState(() => _selectedEventId = newVal);
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Bước 1: Chọn hình thức & nhập thông tin đóng góp
        HeritageCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Toggle Đơn lẻ vs Hộ gia đình
              Container(
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: AppColors.border),
                ),
                padding: const EdgeInsets.all(4),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildScopeSegment(
                        selected: _scope == ContributionScope.individual,
                        icon: Icons.person,
                        label: appTr('Cá Nhân (Đơn lẻ)'),
                        onTap: () {
                          setState(() {
                            _scope = ContributionScope.individual;
                            _errorMessage = null;
                          });
                        },
                      ),
                    ),
                    Expanded(
                      child: _buildScopeSegment(
                        selected: _scope == ContributionScope.jointGroup,
                        icon: Icons.family_restroom,
                        label: appTr('Hộ Gia Đình / Nhóm'),
                        onTap: () {
                          setState(() {
                            _scope = ContributionScope.jointGroup;
                            _errorMessage = null;
                            if (_groupAllocations.isEmpty) {
                              _initializeDefaultGroupAllocations(memberList);
                            }
                          });
                        },
                      ),
                    ),
                  ],
                ),
              ),

              if (_scope == ContributionScope.individual) ...[
                Text(
                  appTr('1. Chọn hoặc nhập số tiền công đức (VNĐ) *'),
                  style: TextStyle(
                    fontFamily: AppTypography.serif,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 12),

                // Lưới chọn mệnh giá rõ ràng
                LayoutBuilder(
                  builder: (context, box) {
                    final cols = box.maxWidth >= 460 ? 3 : 2;
                    final itemWidth = (box.maxWidth - (cols - 1) * 10) / cols;
                    return Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: _presetAmounts.map((amt) {
                        final isMatched = (currentAmount - amt).abs() < 1;
                        return SizedBox(
                          width: itemWidth,
                          child: InkWell(
                            onTap: () {
                              setState(() {
                                _amountCtrl.text = amt.toInt().toString();
                              });
                            },
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: isMatched
                                    ? AppColors.primarySoft
                                    : AppColors.surfaceSubtle,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.md,
                                ),
                                border: Border.all(
                                  color: isMatched
                                      ? AppColors.primary
                                      : AppColors.border,
                                  width: isMatched ? 2 : 1,
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  _currencyFormat.format(amt),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.mono(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: isMatched
                                        ? AppColors.primary
                                        : AppColors.ink,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
                const SizedBox(height: 14),

                TextField(
                  controller: _amountCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: const [VndAmountFormatter()],
                  onChanged: (_) => setState(() {}),
                  style: AppTypography.mono(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                  decoration: InputDecoration(
                    labelText: appTr('Số tiền tùy chỉnh'),
                    suffixIcon: const VndAmountSuffix(),
                    suffixStyle: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: AppColors.inkSecondary,
                    ),
                    filled: true,
                    fillColor: AppColors.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                ),
              ] else ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.diversity_3,
                                color: AppColors.primary,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  appTr('Phân bổ thành viên trong gia đình'),
                                  style: TextStyle(
                                    fontFamily: AppTypography.serif,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          HeritageStatusBadge(
                            label: appTr(
                              '${_groupAllocations.length} thành viên',
                            ),
                            tone: HeritageBadgeTone.primary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        appTr(
                          'Một người đứng ra quét VietQR thanh toán tổng tiền. Sổ Cái sẽ ghi danh và xuất phiếu thu phân bổ chi tiết cho từng người.',
                        ),
                        style: TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 12,
                          color: AppColors.inkSecondary,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 14),
                      ...List.generate(_groupAllocations.length, (index) {
                        return _buildAllocationRow(
                          index,
                          _groupAllocations[index],
                          memberList,
                        );
                      }),
                      const SizedBox(height: 4),
                      OutlinedButton.icon(
                        onPressed: () => _addGroupAllocationRow(memberList),
                        icon: const Icon(Icons.person_add_alt_1, size: 18),
                        label: Text(
                          appTr('＋ Thêm Thành Viên Trong Gia Đình / Nhóm'),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.gold),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                          ),
                          padding: const EdgeInsets.symmetric(
                            vertical: 12,
                            horizontal: 12,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                appTr('Tổng số tiền chuyển khoản (Cả nhà):'),
                                style: TextStyle(
                                  fontFamily: AppTypography.sans,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _currencyFormat.format(_totalGroupAmount),
                              style: AppTypography.mono(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 20),

              Text(
                appTr('2. Lời đóng góp / Lời chúc mừng dòng họ'),
                style: TextStyle(
                  fontFamily: AppTypography.serif,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _noteCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  hintText: _scope == ContributionScope.jointGroup
                      ? appTr(
                          'VD: Gia đình con cháu kính đóng góp ngày Đại lễ Giỗ Tổ...',
                        )
                      : appTr(
                          'VD: Con cháu chi 2 kính đóng góp ngày Đại lễ Giỗ Tổ...',
                        ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  contentPadding: const EdgeInsets.all(12),
                ),
              ),
              const SizedBox(height: 20),

              if (_errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.dangerSoft,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    border: Border.all(color: AppColors.danger),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: AppColors.danger,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(
                            color: AppColors.danger,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              ElevatedButton.icon(
                onPressed:
                    _isGenerating || !canGenerate || selectedEventValue == null
                    ? null
                    : () => _handleGenerateQr(selectedEventValue),
                icon: _isGenerating
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.qr_code_2, size: 20),
                label: Text(
                  _isGenerating
                      ? appTr('Đang tạo mã VietQR...')
                      : _scope == ContributionScope.jointGroup
                      ? appTr('Tạo Mã VietQR Đóng góp Cho Cả Gia Đình')
                      : appTr('Tạo Mã VietQR Thanh Toán Ngân Hàng'),
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildScopeSegment({
    required bool selected,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          boxShadow: selected ? AppShadows.cardShadow : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 17,
              color: selected ? AppColors.primary : AppColors.inkSecondary,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: AppTypography.sans,
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: selected ? AppColors.primary : AppColors.inkSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreGeneratePreviewCard(
    AsyncValue<ClanBankingInfoDto> bankingAsync,
  ) {
    final previewAmount = _currentPreviewAmount;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.gold, width: 2),
        boxShadow: AppShadows.elevatedShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [
              HeritageStatusBadge(
                label: 'VietQR · Napas 247',
                tone: HeritageBadgeTone.primary,
              ),
              HeritageStatusBadge(
                label: appTr('Khớp sổ tự động'),
                tone: HeritageBadgeTone.emerald,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.goldSoft,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.gold.withValues(alpha: 0.45)),
            ),
            child: Column(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: AppColors.gold, width: 1.5),
                  ),
                  child: const Icon(
                    Icons.qr_code_2,
                    size: 40,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  appTr('MỨC CÔNG ĐỨC ĐANG CHỌN'),
                  style: TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: AppColors.inkMuted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _currencyFormat.format(previewAmount),
                  style: AppTypography.mono(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _scope == ContributionScope.jointGroup
                      ? appTr(
                          'Phân bổ ${_groupAllocations.length} thành viên • Xuất phiếu thu chi tiết',
                        )
                      : appTr('Nhấn "Tạo Mã VietQR" để sinh mã QR động'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 12,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          bankingAsync.when(
            data: (banking) => Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surfaceSubtle,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    appTr(
                      'QUỸ DÒNG HỌ TIẾP NHẬN: ${banking.clanName ?? 'Gia tộc'}',
                    ),
                    style: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _copyableRow(
                    appTr('Ngân hàng'),
                    banking.bankName ?? appTr('Ngân hàng đối tác'),
                  ),
                  const Divider(height: 14, color: AppColors.border),
                  _copyableRow(
                    appTr('Số tài khoản'),
                    banking.bankAccountNumber,
                    canCopy: true,
                    isBold: true,
                  ),
                  const Divider(height: 14, color: AppColors.border),
                  _copyableRow(appTr('Chủ tài khoản'), banking.bankAccountName),
                ],
              ),
            ),
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => context.push('/contributions/my-history'),
            icon: const Icon(Icons.receipt_long, size: 18),
            label: Text(appTr('Xem Sổ Phiếu Thu Của Tôi')),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.emerald,
              side: const BorderSide(color: AppColors.emerald),
              minimumSize: const Size.fromHeight(46),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGeneratedQrFrameCard() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.gold, width: 2),
        boxShadow: AppShadows.elevatedShadow,
      ),
      child: Column(
        children: [
          HeritageStatusBadge(
            label: _committedAllocations.isNotEmpty
                ? appTr(
                    'VietQR Hộ gia đình (${_committedAllocations.length} người) đã sẵn sàng',
                  )
                : appTr('Mã VietQR động đã sẵn sàng hạch toán'),
            tone: HeritageBadgeTone.emerald,
            icon: Icons.check_circle,
          ),
          const SizedBox(height: 14),

          // Banner tự động lắng nghe Webhook ngân hàng
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.emeraldSoft,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              border: Border.all(
                color: AppColors.emerald.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      AppColors.emerald,
                    ),
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    appTr(
                      'Cổng Webhook đang tự động chờ tín hiệu từ ngân hàng... Bạn có thể chuyển tab khác, hệ thống vẫn tiếp tục lắng nghe và tự cập nhật khi nhận được tiền.',
                    ),
                    style: TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.emerald,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: ref.watch(activeVietQrPaymentProvider).isCheckingNow
                  ? null
                  : () async {
                      final confirmed = await ref
                          .read(activeVietQrPaymentProvider.notifier)
                          .checkNow();
                      if (!mounted || confirmed) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            appTr(
                              'Chưa nhận được xác nhận từ ngân hàng. Hệ thống sẽ tiếp tục tự động kiểm tra.',
                            ),
                          ),
                          duration: Duration(seconds: 3),
                        ),
                      );
                    },
              icon: const Icon(Icons.sync_rounded, size: 16),
              label: Text(
                ref.watch(activeVietQrPaymentProvider).isCheckingNow
                    ? appTr('Đang kiểm tra...')
                    : appTr('Tôi đã chuyển khoản · Kiểm tra ngay'),
                style: const TextStyle(fontSize: 12.5),
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Khung mã VietQR viền vàng kim
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 284),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(color: AppColors.gold, width: 2),
                boxShadow: AppShadows.cardShadow,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.goldSoft,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(14),
                      ),
                      border: Border(
                        bottom: BorderSide(color: AppColors.border),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'VietQR',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.gold,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'Napas 247',
                                style: TextStyle(
                                  color: AppColors.ink,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            _generatedQr!.bankName.split('-').first.trim(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.inkSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: QrImageView(
                      data: _buildVietQrPayload(_generatedQr!),
                      version: QrVersions.auto,
                      size: 224,
                      padding: const EdgeInsets.all(12),
                      backgroundColor: Colors.white,
                      eyeStyle: const QrEyeStyle(
                        eyeShape: QrEyeShape.square,
                        color: Colors.black,
                      ),
                      dataModuleStyle: const QrDataModuleStyle(
                        dataModuleShape: QrDataModuleShape.square,
                        color: Colors.black,
                      ),
                      errorCorrectionLevel: QrErrorCorrectLevel.M,
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Text(
                      appTr('Quét bằng ứng dụng Ngân hàng bất kỳ'),
                      style: TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 11,
                        color: AppColors.inkSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          Text(
            _currencyFormat.format(_generatedQr!.amount),
            style: AppTypography.mono(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 18),

          LayoutBuilder(
            builder: (context, box) {
              final resetBtn = OutlinedButton(
                onPressed: () {
                  ref.read(activeVietQrPaymentProvider.notifier).clearSession();
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  minimumSize: const Size.fromHeight(48),
                  side: const BorderSide(color: AppColors.primary),
                ),
                child: Text(appTr('Nhập Lại / Chọn Lại')),
              );
              final historyBtn = OutlinedButton.icon(
                onPressed: () => context.push('/contributions/my-history'),
                icon: const Icon(Icons.receipt_long, size: 18),
                label: Text(appTr('Xem Sổ Phiếu Thu Của Tôi')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.emerald,
                  side: const BorderSide(color: AppColors.emerald),
                  minimumSize: const Size.fromHeight(48),
                ),
              );
              if (box.maxWidth >= 460) {
                return Row(
                  children: [
                    Expanded(child: resetBtn),
                    const SizedBox(width: 12),
                    Expanded(child: historyBtn),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [resetBtn, const SizedBox(height: 10), historyBtn],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildGeneratedDetailsColumn() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_committedAllocations.isNotEmpty) ...[
          HeritageCard(
            padding: const EdgeInsets.all(16),
            backgroundColor: AppColors.goldSoft,
            borderColor: AppColors.gold.withValues(alpha: 0.6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.group, color: AppColors.primary, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        appTr(
                          'Phân bổ công đức theo Hộ Gia Đình (${_committedAllocations.length} người):',
                        ),
                        style: const TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ..._committedAllocations.map(
                  (alloc) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '• ${alloc.memberName} (${alloc.generation})',
                            style: const TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${_currencyFormat.format(alloc.amount)} (${alloc.percentage.toStringAsFixed(0)}%)',
                          style: AppTypography.mono(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Hộp cú pháp chuyển khoản chuẩn hóa nổi bật
        HeritageCard(
          padding: const EdgeInsets.all(16),
          backgroundColor: AppColors.surfaceSubtle,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      appTr('Cú pháp chuyển khoản chuẩn hóa (bắt buộc)'),
                      style: TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _copyToClipboard(
                      _generatedQr!.transferContent,
                      appTr('Nội dung chuyển khoản'),
                    ),
                    icon: const Icon(Icons.copy, size: 15),
                    label: Text(appTr('Sao chép')),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(color: AppColors.gold),
                ),
                child: SelectableText(
                  _generatedQr!.transferContent,
                  style: AppTypography.mono(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Thông tin tài khoản thụ hưởng
        HeritageCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _copyableRow(
                appTr('Ngân hàng thụ hưởng'),
                _generatedQr!.bankName,
              ),
              const Divider(height: 16, color: AppColors.border),
              _copyableRow(
                appTr('Số tài khoản'),
                _generatedQr!.accountNumber,
                canCopy: true,
                isBold: true,
              ),
              const Divider(height: 16, color: AppColors.border),
              _copyableRow(
                appTr('Tên chủ tài khoản'),
                _generatedQr!.accountName,
              ),
              const Divider(height: 16, color: AppColors.border),
              _copyableRow(
                appTr('Nội dung chuyển khoản'),
                _generatedQr!.transferContent,
                canCopy: true,
                isBold: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        HeritageCard(
          padding: const EdgeInsets.all(16),
          backgroundColor: AppColors.emeraldSoft,
          borderColor: AppColors.emerald.withValues(alpha: 0.35),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.bolt, color: AppColors.emerald, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: RichText(
                  text: TextSpan(
                    style: TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 12.5,
                      color: AppColors.ink,
                      height: 1.45,
                    ),
                    children: [
                      TextSpan(
                        text: appTr('Chờ xác nhận thanh toán. '),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.emerald,
                        ),
                      ),
                      TextSpan(
                        text: appTr(
                          'Giữ nguyên nội dung chuyển khoản. Phiếu thu xuất hiện khi giao dịch của lượt VietQR này được hệ thống hoặc thủ quỹ xác nhận.',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAllocationRow(
    int index,
    AllocationItemState item,
    List<BranchMemberItem> members,
  ) {
    final selectedMember =
        (item.memberId != null &&
            members.any((m) => m.memberId == item.memberId))
        ? item.memberId
        : null;

    final avatar = CircleAvatar(
      radius: 14,
      backgroundColor: AppColors.primarySoft,
      child: Text(
        '${index + 1}',
        style: AppTypography.mono(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.primary,
        ),
      ),
    );

    final memberField = DropdownButtonFormField<String>(
      key: ValueKey('alloc_${index}_${selectedMember ?? "none"}'),
      isExpanded: true,
      menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
      borderRadius: AppTheme.dropdownBorderRadius,
      dropdownColor: AppColors.surface,
      style: AppTheme.dropdownTextStyle,
      icon: AppTheme.dropdownIcon,
      initialValue: selectedMember,
      decoration: InputDecoration(
        labelText: appTr('Chọn con cháu / thành viên *'),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 10,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
      ),
      items: members.map((m) {
        return DropdownMenuItem<String>(
          value: m.memberId,
          child: Text(
            '${m.fullName} (${m.roleInBranch})',
            style: const TextStyle(
              fontFamily: AppTypography.sans,
              fontSize: 12.5,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        );
      }).toList(),
      onChanged: (newId) {
        if (newId == null) return;
        final found = members.firstWhere((m) => m.memberId == newId);
        setState(() {
          item.memberId = found.memberId;
          item.memberName = found.fullName;
          item.generation = found.roleInBranch;
        });
      },
    );

    final amountField = TextField(
      controller: item.amountController,
      keyboardType: TextInputType.number,
      inputFormatters: const [VndAmountFormatter()],
      style: AppTypography.mono(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: AppColors.primary,
      ),
      decoration: InputDecoration(
        labelText: appTr('Số tiền (VNĐ) *'),
        suffixIcon: const VndAmountSuffix(),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 10,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
      ),
      onChanged: (_) => setState(() {}),
    );

    final removeBtn = _groupAllocations.length > 1
        ? IconButton(
            onPressed: () => _removeGroupAllocationRow(index),
            icon: const Icon(
              Icons.remove_circle_outline,
              color: AppColors.danger,
              size: 20,
            ),
            tooltip: appTr('Xóa người này'),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          )
        : null;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: AppColors.border),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          if (box.maxWidth >= 520) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                avatar,
                const SizedBox(width: 10),
                Expanded(flex: 5, child: memberField),
                const SizedBox(width: 10),
                Expanded(flex: 4, child: amountField),
                if (removeBtn != null) ...[const SizedBox(width: 6), removeBtn],
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  avatar,
                  const SizedBox(width: 8),
                  Expanded(child: memberField),
                  if (removeBtn != null) ...[
                    const SizedBox(width: 6),
                    removeBtn,
                  ],
                ],
              ),
              const SizedBox(height: 10),
              amountField,
            ],
          );
        },
      ),
    );
  }

  Widget _copyableRow(
    String label,
    String value, {
    bool canCopy = false,
    bool isBold = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          flex: 4,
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
          flex: 6,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 2,
                  style: isBold
                      ? AppTypography.mono(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        )
                      : const TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                ),
              ),
              if (canCopy) ...[
                const SizedBox(width: 6),
                InkWell(
                  onTap: () => _copyToClipboard(value, label),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(Icons.copy, size: 16, color: AppColors.primary),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
