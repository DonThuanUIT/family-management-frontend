import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/security/rbac_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/error_message_box.dart';
import '../../../../core/widgets/text_editing_dialog.dart';
import '../../../../core/widgets/heritage_shell_scope.dart';
import '../../../auth/presentation/providers/auth_state_provider.dart';
import '../../../contribution/data/models/contribution_models.dart';
import '../../../contribution/presentation/providers/contribution_ui_provider.dart';
import '../../../event/presentation/providers/event_providers.dart';
import '../../../shared/presentation/widgets/heritage_nav_bar.dart';
import '../../../../core/theme/app_theme.dart';

import '../../../../core/l10n/app_translator.dart';

/// Mục Thông Tin & Cấu Hình Dòng Họ (Clan Settings & Information)
/// Tách rời tài khoản ngân hàng thụ hưởng dòng họ khỏi hồ sơ cá nhân.
/// Tích hợp lưu trữ bảng định giá benchmark hiện vật cúng tiến (US-10).
/// Phân quyền Dual-RBAC rõ ràng:
/// - Trưởng Tộc / Admin: Toàn quyền cập nhật tài khoản ngân hàng, thông tin dòng họ, thêm/xóa benchmark.
/// - Thủ Quỹ: Có quyền thêm/xóa định mức benchmark hiện vật.
/// - Thành Viên / Trưởng Chi: Chỉ xem thông tin, quét mã VietQR và tra cứu định mức.
class ClanInformationScreen extends ConsumerStatefulWidget {
  final int initialTabIndex;

  const ClanInformationScreen({super.key, this.initialTabIndex = 0});

  @override
  ConsumerState<ClanInformationScreen> createState() =>
      _ClanInformationScreenState();
}

class _ClanInformationScreenState extends ConsumerState<ClanInformationScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final currencyFormatter = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
  String? _selectedEventId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 2),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(dualRbacSessionProvider);
    final authState = ref.watch(authStateProvider);
    final bankingAsync = ref.watch(clanBankingInfoProvider);
    final eventsState = ref.watch(eventListProvider);

    final isClanHead =
        session.isClanHead ||
        session.isAdmin ||
        authState.user?.roles.contains('ROLE_CLAN_HEAD') == true ||
        authState.user?.roles.contains('ROLE_ADMIN') == true;

    final canManageBenchmarks =
        _selectedEventId != null &&
        ref.watch(canManageContributionEventProvider(_selectedEventId!));

    final isInsideShell = HeritageShellScope.isInside(context);

    return Scaffold(
      backgroundColor: HeritageShellScope.scaffoldBackgroundColor(context),
      appBar: HeritageShellScope.appBarOrNull(
        context,
        const HeritageNavBar(currentRoute: '/clan-info'),
      ),
      bottomNavigationBar: isInsideShell
          ? null
          : const HeritageBottomNavBar(currentRoute: '/clan-info'),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 780;
          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: isWide ? 32 : 16,
              vertical: 24,
            ),
            child: Center(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header Banner
                    _buildHeaderBanner(context, isClanHead, isWide),
                    const SizedBox(height: 20),

                    // Tab Selector
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: TabBar(
                        controller: _tabController,
                        isScrollable: !isWide,
                        tabAlignment: isWide
                            ? TabAlignment.fill
                            : TabAlignment.start,
                        labelColor: AppColors.primary,
                        unselectedLabelColor: AppColors.inkSecondary,
                        indicatorColor: AppColors.primary,
                        indicatorWeight: 3,
                        labelStyle: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                        unselectedLabelStyle: const TextStyle(
                          fontWeight: FontWeight.normal,
                          fontSize: 14,
                        ),
                        tabs: [
                          Tab(
                            icon: Icon(Icons.account_balance, size: 20),
                            text: appTr('Tài Khoản Ngân Hàng & VietQR'),
                          ),
                          Tab(
                            icon: Icon(Icons.price_check, size: 20),
                            text: appTr('Định Giá Benchmark Hiện Vật'),
                          ),
                          Tab(
                            icon: Icon(Icons.assured_workload, size: 20),
                            text: appTr('Hồ Sơ & Lược Sử Dòng Họ'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Tab Content
                    AnimatedBuilder(
                      animation: _tabController,
                      builder: (context, _) {
                        final index = _tabController.index;
                        if (index == 0) {
                          return _buildBankingTab(
                            context,
                            bankingAsync,
                            isClanHead,
                            isWide,
                          );
                        } else if (index == 1) {
                          return _buildBenchmarksTab(
                            context,
                            eventsState,
                            canManageBenchmarks,
                            isWide,
                          );
                        } else {
                          return _buildClanProfileTab(
                            context,
                            bankingAsync,
                            isClanHead,
                            isWide,
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // 1. Header Banner
  Widget _buildHeaderBanner(
    BuildContext context,
    bool isClanHead,
    bool isWide,
  ) {
    final badge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isClanHead
            ? AppColors.emerald.withAlpha(45)
            : Colors.white.withAlpha(20),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isClanHead ? AppColors.emeraldSoft : Colors.white38,
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isClanHead ? Icons.verified_user : Icons.visibility_outlined,
            size: 13,
            color: isClanHead ? AppColors.emeraldSoft : Colors.white70,
          ),
          const SizedBox(width: 5),
          Text(
            isClanHead
                ? appTr('Quyền Quản Trị: Trưởng Tộc')
                : appTr('Chế Độ Xem: Thành Viên'),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: isClanHead ? AppColors.emeraldSoft : Colors.white70,
            ),
          ),
        ],
      ),
    );

    final emblem = Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: AppColors.gold.withAlpha(40),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.gold, width: 1.5),
      ),
      child: const Center(
        child: Icon(
          Icons.assured_workload,
          color: AppColors.goldBright,
          size: 28,
        ),
      ),
    );

    return Container(
      padding: EdgeInsets.all(isWide ? 22 : 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.sidebarBg, AppColors.sidebarSurface],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppShadows.elevatedShadow,
      ),
      child: isWide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                emblem,
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        alignment: WrapAlignment.spaceBetween,
                        children: [
                          Text(
                            appTr('Thông Tin & Cấu Hình Dòng Họ'),
                            style: TextStyle(
                              fontFamily: AppTypography.serif,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: AppColors.sidebarText,
                              letterSpacing: -0.3,
                            ),
                          ),
                          badge,
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        appTr(
                          'Quản lý tài khoản ngân hàng thụ hưởng VietQR chính thức và bảng định mức giá tham chiếu quy đổi hiện vật đóng góp của toàn Dòng họ.',
                        ),
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.sidebarMuted,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    emblem,
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        appTr('Thông Tin & Cấu Hình Dòng Họ'),
                        style: TextStyle(
                          fontFamily: AppTypography.serif,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.sidebarText,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                badge,
                const SizedBox(height: 10),
                Text(
                  appTr(
                    'Quản lý tài khoản ngân hàng thụ hưởng VietQR chính thức và bảng định mức giá tham chiếu quy đổi hiện vật đóng góp của toàn Dòng họ.',
                  ),
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.sidebarMuted,
                    height: 1.4,
                  ),
                ),
              ],
            ),
    );
  }

  // 2. Tab 1: Tài Khoản Ngân Hàng & VietQR
  Widget _buildBankingTab(
    BuildContext context,
    AsyncValue<ClanBankingInfoDto> bankingAsync,
    bool isClanHead,
    bool isWide,
  ) {
    return bankingAsync.when(
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 60),
          child: CircularProgressIndicator(),
        ),
      ),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            formatErrorMessage(e),
            style: const TextStyle(color: AppColors.danger),
          ),
        ),
      ),
      data: (banking) {
        final qrUrl =
            (banking.bankAccountNumber.isNotEmpty && banking.bankBin.isNotEmpty)
            ? appTr(
                'https://img.vietqr.io/image/${banking.bankBin}-${banking.bankAccountNumber}-${banking.qrTemplate}.png?amount=0&addInfo=${Uri.encodeComponent(banking.clanName ?? 'Đóng góp dòng họ')}&accountName=${Uri.encodeComponent(banking.bankAccountName)}',
              )
            : null;

        final editBtn = isClanHead
            ? ElevatedButton.icon(
                onPressed: () => _showEditClanBankingDialog(context, banking),
                icon: const Icon(Icons.edit_note, size: 18),
                label: Text(appTr('Cập Nhật Tài Khoản')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              )
            : null;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: EdgeInsets.all(isWide ? 24 : 18),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
                boxShadow: AppShadows.cardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.account_balance,
                          color: AppColors.primary,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              appTr(
                                'Tài Khoản Ngân Hàng Thụ Hưởng Chính Thức Của Dòng Họ',
                              ),
                              style: TextStyle(
                                fontFamily: AppTypography.serif,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.ink,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              appTr(
                                'Được dùng làm tài khoản thụ hưởng khi con cháu quét mã VietQR dâng lễ hoặc đóng góp trực tuyến.',
                              ),
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (isWide && editBtn != null) ...[
                        const SizedBox(width: 12),
                        editBtn,
                      ],
                    ],
                  ),
                  if (!isWide && editBtn != null) ...[
                    const SizedBox(height: 12),
                    Align(alignment: Alignment.centerRight, child: editBtn),
                  ],
                  const Divider(height: 32),
                  if (isWide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: _buildBankingDetailsColumn(banking)),
                        const SizedBox(width: 32),
                        _buildQrCodeCard(banking, qrUrl),
                      ],
                    )
                  else ...[
                    _buildBankingDetailsColumn(banking),
                    const SizedBox(height: 24),
                    Center(child: _buildQrCodeCard(banking, qrUrl)),
                  ],
                  const SizedBox(height: 20),
                  if (!isClanHead)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.shield_outlined,
                            size: 18,
                            color: AppColors.emerald,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              appTr(
                                'Tài khoản ngân hàng thụ hưởng này được xác thực và bảo mật 100%. Mọi biến động số dư từ chuyển khoản quét VietQR đều tự động đồng bộ vào Sổ Cái Gia Tộc.',
                              ),
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.inkSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildBankingDetailsColumn(ClanBankingInfoDto banking) {
    return Column(
      children: [
        _buildInfoTile(
          icon: Icons.account_balance,
          label: appTr('Ngân hàng thụ hưởng'),
          value: appTr(
            '${banking.bankName ?? "Napas 247"} (Mã BIN: ${banking.bankBin})',
          ),
        ),
        const SizedBox(height: 10),
        _buildInfoTile(
          icon: Icons.numbers,
          label: appTr('Số tài khoản thụ hưởng'),
          value: banking.bankAccountNumber.isNotEmpty
              ? banking.bankAccountNumber
              : appTr('Chưa cấu hình số tài khoản'),
          isMonospace: true,
          copyable: banking.bankAccountNumber.isNotEmpty,
          onCopy: () {
            Clipboard.setData(ClipboardData(text: banking.bankAccountNumber));
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  appTr('Đã sao chép số tài khoản vào bộ nhớ tạm!'),
                ),
                backgroundColor: AppColors.emerald,
              ),
            );
          },
        ),
        const SizedBox(height: 10),
        _buildInfoTile(
          icon: Icons.person_pin,
          label: appTr('Tên chủ tài khoản thụ hưởng'),
          value: banking.bankAccountName.isNotEmpty
              ? banking.bankAccountName
              : appTr('HỘI ĐỒNG GIA TỘC DÒNG HỌ'),
          isMonospace: true,
        ),
        const SizedBox(height: 10),
        _buildInfoTile(
          icon: Icons.qr_code,
          label: appTr('Mẫu hiển thị VietQR'),
          value: banking.qrTemplate == 'compact2'
              ? appTr('Chuẩn VietQR Vector (Đầy đủ thông tin)')
              : banking.qrTemplate,
        ),
      ],
    );
  }

  Widget _buildQrCodeCard(ClanBankingInfoDto banking, String? qrUrl) {
    return Container(
      width: 240,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.gold, width: 1.5),
        boxShadow: AppShadows.cardShadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.qr_code_2, color: AppColors.primary, size: 18),
              SizedBox(width: 6),
              Text(
                appTr('Mã VietQR Dòng Họ'),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12.5,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (qrUrl != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                qrUrl,
                width: 200,
                height: 200,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => Container(
                  width: 200,
                  height: 200,
                  color: AppColors.surface,
                  child: const Center(
                    child: Icon(
                      Icons.qr_code_scanner,
                      size: 64,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
            )
          else
            Container(
              width: 200,
              height: 200,
              color: AppColors.surface,
              child: Center(
                child: Text(
                  appTr('Chưa có mã QR'),
                  style: TextStyle(color: AppColors.inkMuted),
                ),
              ),
            ),
          const SizedBox(height: 10),
          Text(
            appTr('Quét bằng App mọi ngân hàng\n(Napas 247 nhận tiền tức thì)'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10.5,
              color: AppColors.inkSecondary,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }

  // 3. Tab 2: Định Giá Benchmark Hiện Vật
  Widget _buildBenchmarksTab(
    BuildContext context,
    EventListState eventsState,
    bool canManageBenchmarks,
    bool isWide,
  ) {
    final benchmarksAsync =
        _selectedEventId != null && _selectedEventId!.isNotEmpty
        ? ref.watch(eventBenchmarksProvider(_selectedEventId!))
        : ref.watch(clanBenchmarksProvider);

    final addBenchmarkBtn = canManageBenchmarks
        ? ElevatedButton.icon(
            onPressed: () => _showAddBenchmarkDialog(context),
            icon: const Icon(Icons.add_circle_outline, size: 18),
            label: Text(appTr('Thêm Định Mức Mới')),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.emerald,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          )
        : null;

    final dropdownWidget = eventsState.isLoading
        ? const SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : DropdownButtonHideUnderline(
            child: DropdownButton<String?>(
              menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
              borderRadius: AppTheme.dropdownBorderRadius,
              dropdownColor: AppColors.surface,
              style: AppTheme.dropdownTextStyle,
              icon: AppTheme.dropdownIcon,
              value: _selectedEventId,
              isDense: true,
              isExpanded: true,
              items: [
                DropdownMenuItem(
                  value: null,
                  child: Text(
                    appTr('Tất cả định mức của Dòng họ'),
                    style: TextStyle(fontSize: 13),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                ...eventsState.events.map((e) {
                  return DropdownMenuItem<String?>(
                    value: e.eventId,
                    child: Text(
                      e.eventName,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }),
              ],
              onChanged: (val) {
                setState(() => _selectedEventId = val);
              },
            ),
          );

    return Container(
      padding: EdgeInsets.all(isWide ? 24 : 18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.goldSoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.price_check,
                  color: AppColors.goldText,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appTr('Bảng Định Mức Giá Tham Chiếu Quy Đổi Hiện Vật'),
                      style: TextStyle(
                        fontFamily: AppTypography.serif,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.ink,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      appTr(
                        'Định mức do Ban Tổ Chức & Hội Đồng Gia Tộc ban hành để quy đổi hiện vật đóng góp thành giá trị tương đương.',
                      ),
                      style: TextStyle(fontSize: 12, color: AppColors.inkMuted),
                    ),
                  ],
                ),
              ),
              if (isWide && addBenchmarkBtn != null) ...[
                const SizedBox(width: 12),
                addBenchmarkBtn,
              ],
            ],
          ),
          if (!isWide && addBenchmarkBtn != null) ...[
            const SizedBox(height: 12),
            Align(alignment: Alignment.centerRight, child: addBenchmarkBtn),
          ],
          const SizedBox(height: 16),

          // Event Filter Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: isWide
                ? Row(
                    children: [
                      const Icon(
                        Icons.celebration_outlined,
                        size: 18,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        appTr('Sự kiện áp dụng:'),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12.5,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: dropdownWidget),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.celebration_outlined,
                            size: 17,
                            color: AppColors.primary,
                          ),
                          SizedBox(width: 8),
                          Text(
                            appTr('Sự kiện áp dụng:'),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12.5,
                              color: AppColors.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      dropdownWidget,
                    ],
                  ),
          ),
          const SizedBox(height: 20),

          // Benchmarks List / Table
          benchmarksAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (e, _) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  formatErrorMessage(e),
                  style: const TextStyle(color: AppColors.danger),
                ),
              ),
            ),
            data: (benchmarks) {
              if (benchmarks.isEmpty) {
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: AppColors.canvas,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.inventory_2_outlined,
                        size: 44,
                        color: AppColors.inkMuted,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        appTr(
                          'Chưa có định mức hiện vật nào được ban hành cho sự kiện này.',
                        ),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        appTr(
                          'Các hiện vật đóng góp chưa có trong định mức có thể quy đổi theo phương thức Hóa đơn thực tế (Invoice) hoặc Thỏa thuận (Agreement).',
                        ),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.inkMuted,
                        ),
                      ),
                      if (canManageBenchmarks) ...[
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () => _showAddBenchmarkDialog(context),
                          icon: const Icon(Icons.add, size: 16),
                          label: Text(appTr('Ban Hành Định Mức Đầu Tiên')),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.emerald,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              }

              return LayoutBuilder(
                builder: (context, tableConstraints) {
                  if (tableConstraints.maxWidth < 720) {
                    return ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: benchmarks.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (ctx, idx) {
                        final item = benchmarks[idx];
                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceSubtle,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: AppColors.primarySoft,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Icon(
                                      Icons.egg_alt_outlined,
                                      size: 16,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.itemName,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                            color: AppColors.ink,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.surface,
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                            border: Border.all(
                                              color: AppColors.border,
                                            ),
                                          ),
                                          child: Text(
                                            appTr('Đơn vị: ${item.unit}'),
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.inkSecondary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (canManageBenchmarks)
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        size: 18,
                                        color: AppColors.danger,
                                      ),
                                      tooltip: appTr('Xóa định mức này'),
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => _confirmDeleteBenchmark(
                                        context,
                                        item,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    appTr('Đơn giá định mức:'),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.inkMuted,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      currencyFormatter.format(item.unitPrice),
                                      style: AppTypography.mono(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.emerald,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                item.note?.isNotEmpty == true
                                    ? item.note!
                                    : appTr('Định mức tiêu chuẩn lễ giỗ'),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.inkSecondary,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  }

                  final tableWidth = math.max(760.0, tableConstraints.maxWidth);
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: tableWidth,
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: const BoxDecoration(
                              color: AppColors.surfaceSubtle,
                              borderRadius: BorderRadius.vertical(
                                top: Radius.circular(8),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 4,
                                  child: Text(
                                    appTr('TÊN HIỆN VẬT ĐÓNG GÓP'),
                                    style: AppTypography.mono(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    appTr('ĐƠN VỊ TÍNH'),
                                    style: AppTypography.mono(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 3,
                                  child: Text(
                                    appTr('ĐƠN GIÁ ĐỊNH MỨC'),
                                    style: AppTypography.mono(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 4,
                                  child: Text(
                                    appTr('QUY CHUẨN & GHI CHÚ'),
                                    style: AppTypography.mono(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 48),
                              ],
                            ),
                          ),
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: benchmarks.length,
                            separatorBuilder: (context, index) => const Divider(
                              height: 1,
                              color: AppColors.border,
                            ),
                            itemBuilder: (ctx, idx) {
                              final item = benchmarks[idx];
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: idx % 2 == 0
                                      ? AppColors.surface
                                      : AppColors.canvas,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      flex: 4,
                                      child: Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(6),
                                            decoration: BoxDecoration(
                                              color: AppColors.primarySoft,
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: const Icon(
                                              Icons.egg_alt_outlined,
                                              size: 16,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              item.itemName,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 13.5,
                                                color: AppColors.ink,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Container(
                                        alignment: Alignment.centerLeft,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.surfaceSubtle,
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                          child: Text(
                                            item.unit,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.inkSecondary,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 3,
                                      child: Text(
                                        currencyFormatter.format(
                                          item.unitPrice,
                                        ),
                                        style: AppTypography.mono(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.emerald,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 4,
                                      child: Text(
                                        item.note?.isNotEmpty == true
                                            ? item.note!
                                            : appTr(
                                                'Định mức tiêu chuẩn lễ giỗ',
                                              ),
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.inkSecondary,
                                        ),
                                      ),
                                    ),
                                    SizedBox(
                                      width: 48,
                                      child: canManageBenchmarks
                                          ? IconButton(
                                              icon: const Icon(
                                                Icons.delete_outline,
                                                size: 18,
                                                color: AppColors.danger,
                                              ),
                                              tooltip: appTr(
                                                'Xóa định mức này',
                                              ),
                                              onPressed: () =>
                                                  _confirmDeleteBenchmark(
                                                    context,
                                                    item,
                                                  ),
                                            )
                                          : null,
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  // 4. Tab 3: Hồ Sơ & Lược Sử Dòng Họ
  Widget _buildClanProfileTab(
    BuildContext context,
    AsyncValue<ClanBankingInfoDto> bankingAsync,
    bool isClanHead,
    bool isWide,
  ) {
    return bankingAsync.when(
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 40),
          child: CircularProgressIndicator(),
        ),
      ),
      error: (e, _) => Center(child: Text(formatErrorMessage(e))),
      data: (clan) {
        final editProfileBtn = isClanHead
            ? ElevatedButton.icon(
                onPressed: () => _showEditClanBankingDialog(
                  context,
                  clan,
                  editProfile: true,
                ),
                icon: const Icon(Icons.edit, size: 16),
                label: Text(appTr('Chỉnh Sửa Hồ Sơ')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
              )
            : null;

        return Container(
          padding: EdgeInsets.all(isWide ? 24 : 18),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
            boxShadow: AppShadows.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.history_edu,
                      color: AppColors.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          appTr('Hồ Sơ Danh Tính & Lược Sử Dòng Họ'),
                          style: TextStyle(
                            fontFamily: AppTypography.serif,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.ink,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          appTr(
                            'Thông tin người lập họ, nhà thờ họ, năm thành lập và quy ước dòng họ.',
                          ),
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isWide && editProfileBtn != null) ...[
                    const SizedBox(width: 12),
                    editProfileBtn,
                  ],
                ],
              ),
              if (!isWide && editProfileBtn != null) ...[
                const SizedBox(height: 12),
                Align(alignment: Alignment.centerRight, child: editProfileBtn),
              ],
              const Divider(height: 32),
              _buildInfoTile(
                icon: Icons.shield,
                label: appTr('Tên dòng họ chính thức'),
                value: clan.clanName ?? appTr('Chưa cập nhật'),
              ),
              const SizedBox(height: 12),
              _buildInfoTile(
                icon: Icons.person_outline,
                label: appTr('Khởi tổ / Thủy tổ dòng họ'),
                value: clan.ancestorName ?? 'Nguyễn Khởi Tổ',
              ),
              const SizedBox(height: 12),
              _buildInfoTile(
                icon: Icons.location_on_outlined,
                label: appTr('Địa chỉ Từ Đường tổ / Nơi phát tích'),
                value: clan.originLocation ?? appTr('Chưa cập nhật'),
              ),
              const SizedBox(height: 12),
              _buildInfoTile(
                icon: Icons.calendar_month_outlined,
                label: appTr('Năm khởi lập dòng họ'),
                value: clan.establishedYear != null
                    ? '${clan.establishedYear}'
                    : appTr('Chưa cập nhật'),
              ),
              const SizedBox(height: 12),
              _buildInfoTile(
                icon: Icons.menu_book_outlined,
                label: appTr('Lược sử & quy ước dòng họ'),
                value: clan.description?.isNotEmpty == true
                    ? clan.description!
                    : appTr('Chưa có lược sử dòng họ.'),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInfoTile({
    required IconData icon,
    required String label,
    required String value,
    bool isMonospace = false,
    bool copyable = false,
    VoidCallback? onCopy,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkMuted,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: isMonospace
                      ? AppTypography.mono(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.ink,
                        )
                      : const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.ink,
                        ),
                ),
              ],
            ),
          ),
          if (copyable) ...[
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.copy, size: 16, color: AppColors.primary),
              onPressed: onCopy,
              tooltip: appTr('Sao chép'),
            ),
          ],
        ],
      ),
    );
  }

  static const List<(String bin, String name)> _vietnamBanks = [
    ('970436', 'Vietcombank'),
    ('970422', 'MBBank'),
    ('970407', 'Techcombank'),
    ('970415', 'VietinBank'),
    ('970418', 'BIDV'),
    ('970405', 'Agribank'),
    ('970416', 'ACB'),
    ('970432', 'VPBank'),
    ('970423', 'TPBank'),
    ('970403', 'Sacombank'),
    ('970437', 'HDBank'),
    ('970441', 'VIB'),
    ('970426', 'MSB'),
    ('970448', 'OCB'),
    ('970443', 'SHB'),
    ('970440', 'SeABank'),
    ('970431', 'Eximbank'),
    ('970449', 'LPBank'),
    ('970428', 'NamABank'),
    ('970409', 'BacABank'),
    ('970454', 'VietCapitalBank (BVBank)'),
    ('970427', 'VietABank'),
    ('970425', 'ABBank'),
    ('970438', 'BaoVietBank'),
    ('970452', 'KienLongBank'),
    ('970412', 'PVcomBank'),
    ('970424', 'ShinhanBank'),
    ('970457', 'WooriBank'),
    ('546034', 'Cake by VPBank'),
    ('963388', 'Timo by BVBank'),
  ];

  // DIALOG 1: Cập nhật tài khoản ngân hàng & thông tin dòng họ (Trưởng tộc only)
  void _showEditClanBankingDialog(
    BuildContext context,
    ClanBankingInfoDto current, {
    bool editProfile = false,
  }) {
    String selectedBankBin = current.bankBin.trim().isNotEmpty
        ? current.bankBin.trim()
        : _vietnamBanks.first.$1;
    final accNumCtrl = TextEditingController(text: current.bankAccountNumber);
    final accNameCtrl = TextEditingController(text: current.bankAccountName);
    final clanNameCtrl = TextEditingController(text: current.clanName ?? '');
    final ancestorCtrl = TextEditingController(
      text: current.ancestorName ?? '',
    );
    final originCtrl = TextEditingController(
      text: current.originLocation ?? '',
    );
    final yearCtrl = TextEditingController(
      text: current.establishedYear?.toString() ?? '',
    );
    final descCtrl = TextEditingController(text: current.description ?? '');

    String selectedTemplate = current.qrTemplate;
    bool isSubmitting = false;

    showTextEditingDialog<void>(
      context: context,
      controllers: [
        accNumCtrl,
        accNameCtrl,
        clanNameCtrl,
        ancestorCtrl,
        originCtrl,
        yearCtrl,
        descCtrl,
      ],
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.settings_suggest,
                  color: AppColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  editProfile
                      ? appTr('Chỉnh sửa hồ sơ dòng họ')
                      : appTr('Chỉnh sửa tài khoản ngân hàng'),
                  style: const TextStyle(
                    fontFamily: AppTypography.serif,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ],
          ),
          content: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 540,
              maxHeight: math.min(600.0, MediaQuery.sizeOf(ctx).height * 0.72),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!editProfile) ...[
                    Text(
                      appTr('THÔNG TIN TÀI KHOẢN NGÂN HÀNG THỤ HƯỞNG'),
                      style: AppTypography.mono(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: selectedBankBin,
                      isExpanded: true,
                      menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
                      borderRadius: AppTheme.dropdownBorderRadius,
                      dropdownColor: AppColors.surface,
                      style: AppTheme.dropdownTextStyle,
                      icon: AppTheme.dropdownIcon,
                      decoration: InputDecoration(
                        labelText: appTr(
                          'Ngân hàng thụ hưởng (chuẩn VietQR) *',
                        ),
                        prefixIcon: Icon(
                          Icons.account_balance_outlined,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                      items: [
                        if (!_vietnamBanks.any((b) => b.$1 == selectedBankBin))
                          DropdownMenuItem(
                            value: selectedBankBin,
                            child: Text(
                              appTr('Ngân hàng khác ($selectedBankBin)'),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        for (final bank in _vietnamBanks)
                          DropdownMenuItem(
                            value: bank.$1,
                            child: Text(
                              '${bank.$2} (${bank.$1})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: isSubmitting
                          ? null
                          : (val) {
                              if (val != null) {
                                setDialogState(() => selectedBankBin = val);
                              }
                            },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: accNumCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: appTr('Số tài khoản ngân hàng thụ hưởng *'),
                        hintText: appTr('Nhập số tài khoản dòng họ...'),
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: accNameCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: InputDecoration(
                        labelText: appTr(
                          'Tên chủ tài khoản thụ hưởng (In hoa) *',
                        ),
                        hintText: appTr(
                          'Ví dụ: NGUYEN TRONG HOANG HOAC DONG HO NGUYEN',
                        ),
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ] else ...[
                    Text(
                      appTr('THÔNG TIN HỒ SƠ & LƯỢC SỬ DÒNG HỌ'),
                      style: AppTypography.mono(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: clanNameCtrl,
                      decoration: InputDecoration(
                        labelText: appTr('Tên Dòng Họ Chính Thức'),
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: ancestorCtrl,
                      decoration: InputDecoration(
                        labelText: appTr('Khởi Tổ / Thủy Tổ'),
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: originCtrl,
                      decoration: InputDecoration(
                        labelText: appTr('Địa chỉ Từ Đường tổ'),
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: yearCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: appTr('Năm thành lập / Khởi lập'),
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descCtrl,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: appTr('Lược sử & quy ước dòng họ'),
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.all(10),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            OutlinedButton(
              onPressed: isSubmitting ? null : () => Navigator.of(ctx).pop(),
              child: Text(appTr('Hủy')),
            ),
            ElevatedButton(
              onPressed: isSubmitting
                  ? null
                  : () async {
                      final bin = selectedBankBin.trim();
                      final accNum = accNumCtrl.text.trim();
                      final accName = accNameCtrl.text.trim();

                      if (bin.length != 6 || int.tryParse(bin) == null) {
                        showWarningMessageBox(
                          context: ctx,
                          title: appTr('Chưa Chọn Ngân Hàng'),
                          message: appTr(
                            'Vui lòng chọn ngân hàng thụ hưởng chuẩn VietQR!',
                          ),
                        );
                        return;
                      }
                      if (accNum.isEmpty) {
                        showWarningMessageBox(
                          context: ctx,
                          title: appTr('Thiếu Số Tài Khoản'),
                          message: appTr(
                            'Vui lòng nhập số tài khoản ngân hàng thụ hưởng của dòng họ!',
                          ),
                        );
                        return;
                      }
                      if (accName.isEmpty) {
                        showWarningMessageBox(
                          context: ctx,
                          title: appTr('Thiếu Tên Chủ Tài Khoản'),
                          message: appTr(
                            'Vui lòng nhập họ và tên chủ tài khoản ngân hàng!',
                          ),
                        );
                        return;
                      }

                      setDialogState(() {
                        isSubmitting = true;
                      });

                      try {
                        final req = UpdateClanBankingRequestDto(
                          bankBin: bin,
                          bankAccountNumber: accNum,
                          bankAccountName: accName,
                          qrTemplate: selectedTemplate,
                          clanName: clanNameCtrl.text.trim(),
                          ancestorName: ancestorCtrl.text.trim(),
                          originLocation: originCtrl.text.trim(),
                          establishedYear: int.tryParse(yearCtrl.text.trim()),
                          description: descCtrl.text.trim(),
                        );

                        await ref
                            .read(contributionUiProvider.notifier)
                            .updateClanBankingInfo(req);
                        if (req.clanName != null &&
                            req.clanName!.trim().isNotEmpty) {
                          ref
                              .read(authStateProvider.notifier)
                              .updateClanName(req.clanName!.trim());
                        }

                        if (context.mounted) {
                          Navigator.of(ctx).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                appTr(
                                  'Cập nhật thông tin dòng họ & tài khoản ngân hàng thành công!',
                                ),
                              ),
                              backgroundColor: AppColors.emerald,
                            ),
                          );
                        }
                      } catch (e) {
                        setDialogState(() {
                          isSubmitting = false;
                        });
                        if (ctx.mounted) {
                          showErrorMessageBox(
                            context: ctx,
                            title: appTr('Lỗi Cập Nhật Tài Khoản Dòng Họ'),
                            error: e,
                          );
                        }
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: isSubmitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(appTr('Lưu Thay Đổi')),
            ),
          ],
        ),
      ),
    );
  }

  // DIALOG 2: Thêm định mức hiện vật cúng tiến mới (Trưởng tộc / Thủ quỹ only)
  void _showAddBenchmarkDialog(BuildContext context) {
    final itemCtrl = TextEditingController();
    final unitCtrl = TextEditingController(text: 'con');
    final priceCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    bool isSubmitting = false;

    showTextEditingDialog<void>(
      context: context,
      controllers: [itemCtrl, unitCtrl, priceCtrl, noteCtrl],
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.emeraldSoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.add_task,
                  color: AppColors.emerald,
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  appTr('Ban Hành Định Mức Hiện Vật Đóng góp'),
                  style: TextStyle(
                    fontFamily: AppTypography.serif,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ],
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    appTr(
                      'Định mức này sẽ được hệ thống áp dụng tự động khi tiếp nhận hiện vật đóng góp theo chuẩn BTC.',
                    ),
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: itemCtrl,
                    decoration: InputDecoration(
                      labelText: appTr('Tên hiện vật / đồ lễ cúng *'),
                      hintText: appTr(
                        'Ví dụ: Heo quay nguyên con, Mâm xôi gà...',
                      ),
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Builder(
                    builder: (context) {
                      final isCompact = MediaQuery.sizeOf(ctx).width < 480;
                      final unitField = TextField(
                        controller: unitCtrl,
                        decoration: InputDecoration(
                          labelText: appTr('Đơn vị tính *'),
                          hintText: appTr('Ví dụ: con, mâm, bộ, bức...'),
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                      );
                      final priceField = TextField(
                        controller: priceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: appTr('Đơn giá định mức (VNĐ) *'),
                          hintText: appTr('Ví dụ: 4000000'),
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                      );
                      if (isCompact) {
                        return Column(
                          children: [
                            unitField,
                            const SizedBox(height: 12),
                            priceField,
                          ],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(child: unitField),
                          const SizedBox(width: 12),
                          Expanded(flex: 2, child: priceField),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: appTr('Quy chuẩn & Ghi chú định mức'),
                      hintText: appTr(
                        'Ví dụ: Heo quay từ 15-20kg loại 1 đóng góp tế tổ...',
                      ),
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.all(10),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            OutlinedButton(
              onPressed: isSubmitting ? null : () => Navigator.of(ctx).pop(),
              child: Text(appTr('Hủy')),
            ),
            ElevatedButton(
              onPressed: isSubmitting
                  ? null
                  : () async {
                      final name = itemCtrl.text.trim();
                      final unit = unitCtrl.text.trim();
                      final price = double.tryParse(
                        priceCtrl.text.replaceAll('.', '').trim(),
                      );

                      if (name.isEmpty) {
                        showWarningMessageBox(
                          context: ctx,
                          title: appTr('Thiếu Tên Hiện Vật'),
                          message: appTr(
                            'Vui lòng nhập tên hiện vật / đồ lễ đóng góp!',
                          ),
                        );
                        return;
                      }
                      if (unit.isEmpty) {
                        showWarningMessageBox(
                          context: ctx,
                          title: appTr('Thiếu Đơn Vị Tính'),
                          message: appTr(
                            'Vui lòng nhập đơn vị tính (ví dụ: con, mâm, kg, bình)!',
                          ),
                        );
                        return;
                      }
                      if (price == null || price <= 0) {
                        showWarningMessageBox(
                          context: ctx,
                          title: appTr('Định Mức Giá Không Hợp Lệ'),
                          message: appTr(
                            'Đơn giá định mức quy đổi phải lớn hơn 0 VNĐ!',
                          ),
                        );
                        return;
                      }

                      final eventIdToUse = _selectedEventId;
                      if (eventIdToUse == null || eventIdToUse.isEmpty) {
                        showWarningMessageBox(
                          context: ctx,
                          title: appTr('Thiếu sự kiện'),
                          message: appTr(
                            'Vui lòng chọn sự kiện trước khi tạo định mức.',
                          ),
                        );
                        return;
                      }

                      setDialogState(() {
                        isSubmitting = true;
                      });

                      try {
                        await ref
                            .read(contributionUiProvider.notifier)
                            .createEventItemBenchmark(
                              eventId: eventIdToUse,
                              request: CreateEventItemBenchmarkRequestDto(
                                itemName: name,
                                unit: unit,
                                unitPrice: price,
                                note: noteCtrl.text.trim(),
                              ),
                            );

                        if (context.mounted) {
                          Navigator.of(ctx).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                appTr(
                                  'Đã ban hành định mức cho "$name" thành công!',
                                ),
                              ),
                              backgroundColor: AppColors.emerald,
                            ),
                          );
                        }
                      } catch (e) {
                        setDialogState(() {
                          isSubmitting = false;
                        });
                        if (ctx.mounted) {
                          showErrorMessageBox(
                            context: ctx,
                            title: appTr('Lỗi Tạo Định Mức Benchmark'),
                            error: e,
                          );
                        }
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.emerald,
                foregroundColor: Colors.white,
              ),
              child: isSubmitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(appTr('Ban Hành Định Mức')),
            ),
          ],
        ),
      ),
    );
  }

  // DIALOG 3: Xác nhận xóa định mức hiện vật
  void _confirmDeleteBenchmark(
    BuildContext context,
    EventItemBenchmarkDto item,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text(appTr('Xác Nhận Xóa Định Mức')),
        content: Text(
          appTr(
            'Bạn có chắc chắn muốn xóa định mức giá của "${item.itemName}" (${currencyFormatter.format(item.unitPrice)}/${item.unit}) không?',
          ),
          style: const TextStyle(fontSize: 13),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(appTr('Hủy')),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              try {
                await ref
                    .read(contributionUiProvider.notifier)
                    .deleteEventItemBenchmark(
                      eventId: item.eventId,
                      benchmarkId: item.benchmarkId,
                    );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        appTr('Đã xóa định mức "${item.itemName}"!'),
                      ),
                      backgroundColor: AppColors.primary,
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(formatErrorMessage(e)),
                      backgroundColor: AppColors.danger,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            child: Text(appTr('Xóa Định Mức')),
          ),
        ],
      ),
    );
  }
}
