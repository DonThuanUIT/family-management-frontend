import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/network/api_response.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/security/rbac_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/error_message_box.dart';
import '../../../../core/widgets/text_editing_dialog.dart';
import '../../../../core/widgets/heritage_card.dart';
import '../../../../core/widgets/heritage_shell_scope.dart';
import '../../../event/presentation/providers/event_providers.dart';
import '../../../shared/presentation/widgets/heritage_nav_bar.dart';
import '../../data/models/contribution_models.dart';
import '../providers/contribution_ui_provider.dart';
import '../services/contribution_pdf_service.dart';
import '../widgets/electronic_receipt_dialog.dart';
import '../../../../core/theme/app_theme.dart';

import '../../../../core/l10n/app_translator.dart';

/// Task #74: Màn hình Quản lý Kho Bảo Vật – Di Sản Dòng Họ và Vòng Đời Hiện Vật Sự Kiện.
/// Chuẩn hóa theo phong cách Warm Editorial Heritage & UI/UX Pro Max:
/// - Tone màu Di sản Hoàng gia: Đỏ son (#8B1E1E), Vàng kim (#D4A017), Xanh ngọc (#2E8B43).
/// - Vùng chạm chuẩn Thumb-friendly >= 42-44pt.
/// - Độ tương phản văn bản cao đạt chuẩn WCAG AA/AAA (>= 4.5:1).
/// - Bộ lọc phân loại danh mục bảo vật tức thì kết hợp tìm kiếm từ khóa thời gian thực.
/// - Tem QR định danh chuẩn khổ in 50x30mm với tính năng sao chép mã 1-chạm.
class ClanAssetInventoryScreen extends ConsumerStatefulWidget {
  const ClanAssetInventoryScreen({super.key});

  @override
  ConsumerState<ClanAssetInventoryScreen> createState() =>
      _ClanAssetInventoryScreenState();
}

class _ClanAssetInventoryScreenState
    extends ConsumerState<ClanAssetInventoryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _searchController = TextEditingController();
  final currencyFormatter = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');

  String _selectedCategory = 'all';
  String _selectedProcessedFilter = 'all';
  final Map<String, String> _categories = {
    'all': appTr('Tất cả phân loại'),
    'altar': appTr('Đồ đồng & Thờ tự'),
    'wood': appTr('Đồ gỗ mỹ nghệ'),
    'ceramic': appTr('Gốm sứ cổ'),
    'genealogy': appTr('Gia phả & Văn tự'),
    'feast': appTr('Cỗ bàn & Đồ lễ tế'),
  };

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_handleTabChange);
  }

  void _handleTabChange() {
    if (!_tabController.indexIsChanging) {
      setState(() {
        _selectedCategory = 'all';
        _selectedProcessedFilter = 'all';
      });
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_handleTabChange);
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  bool _matchesItemCategory(String name, String cat) {
    if (cat == 'all') return true;
    final lower = name.toLowerCase();
    if (cat == 'altar') {
      return lower.contains('đồng') ||
          lower.contains(appTr('đỉnh')) ||
          lower.contains(appTr('lư')) ||
          lower.contains(appTr('hương')) ||
          lower.contains(appTr('thờ')) ||
          lower.contains(appTr('nến')) ||
          lower.contains(appTr('đài'));
    }
    if (cat == 'wood') {
      return lower.contains(appTr('gỗ')) ||
          lower.contains('ngai') ||
          lower.contains(appTr('hoành phi')) ||
          lower.contains(appTr('câu đối')) ||
          lower.contains(appTr('hương án')) ||
          lower.contains(appTr('sập')) ||
          lower.contains(appTr('kỷ'));
    }
    if (cat == 'ceramic') {
      return lower.contains(appTr('gốm')) ||
          lower.contains(appTr('sứ')) ||
          lower.contains(appTr('lục bình')) ||
          lower.contains(appTr('bát tràng')) ||
          lower.contains(appTr('bình hoa'));
    }
    if (cat == 'genealogy') {
      return lower.contains(appTr('phả')) ||
          lower.contains(appTr('sách')) ||
          lower.contains(appTr('văn tự')) ||
          lower.contains(appTr('sắc phong')) ||
          lower.contains(appTr('phổ'));
    }
    if (cat == 'feast') {
      return lower.contains(appTr('cỗ')) ||
          lower.contains('heo') ||
          lower.contains(appTr('lợn')) ||
          lower.contains(appTr('gà')) ||
          lower.contains(appTr('xôi')) ||
          lower.contains(appTr('bánh')) ||
          lower.contains(appTr('rượu')) ||
          lower.contains(appTr('chè')) ||
          lower.contains(appTr('trầu')) ||
          lower.contains('cau') ||
          lower.contains(appTr('quả')) ||
          lower.contains('hoa') ||
          lower.contains(appTr('nếp')) ||
          lower.contains(appTr('đài')) ||
          lower.contains('loa');
    }
    return true;
  }

  int _getCategoryCount(String catKey, ContributionUiState uiState) {
    if (_tabController.index == 0) {
      return catKey == 'all'
          ? uiState.clanAssets.length
          : uiState.clanAssets
                .where((a) => _matchesItemCategory(a.assetName, catKey))
                .length;
    } else if (_tabController.index == 1) {
      final pendings = uiState.inKindReceipts.where(
        (i) => i.processingStatus == InKindProcessingStatus.Pending,
      );
      return catKey == 'all'
          ? pendings.length
          : pendings
                .where((i) => _matchesItemCategory(i.itemName, catKey))
                .length;
    } else {
      final processeds = uiState.inKindReceipts.where(
        (i) => i.processingStatus != InKindProcessingStatus.Pending,
      );
      return catKey == 'all'
          ? processeds.length
          : processeds
                .where((i) => _matchesItemCategory(i.itemName, catKey))
                .length;
    }
  }

  @override
  Widget build(BuildContext context) {
    final uiState = ref.watch(contributionUiProvider);
    final isWide = MediaQuery.of(context).size.width > 850;

    final filteredAssets = uiState.clanAssets.where((a) {
      if (!_matchesItemCategory(a.assetName, _selectedCategory)) return false;
      if (uiState.searchQuery.isEmpty) return true;
      final query = uiState.searchQuery.toLowerCase();
      return a.assetName.toLowerCase().contains(query) ||
          a.storageLocation.toLowerCase().contains(query) ||
          a.assetId.toLowerCase().contains(query);
    }).toList();

    final filteredPending = uiState.inKindReceipts.where((item) {
      if (item.processingStatus != InKindProcessingStatus.Pending) return false;
      if (!_matchesItemCategory(item.itemName, _selectedCategory)) return false;
      if (uiState.searchQuery.isEmpty) return true;
      final q = uiState.searchQuery.toLowerCase();
      final payer = (item.payerMemberName ?? item.payerMemberId).toLowerCase();
      return item.itemName.toLowerCase().contains(q) ||
          item.receiptNumber.toLowerCase().contains(q) ||
          payer.contains(q);
    }).toList();

    // Danh sách lịch sử gốc khớp với phân loại và tìm kiếm (chỉ gồm Tiêu hao & Hoàn trả)
    final processedBase = uiState.inKindReceipts.where((item) {
      if (item.processingStatus == InKindProcessingStatus.Pending) return false;
      if (item.processingStatus == InKindProcessingStatus.AddedToCommonAssets) {
        return false;
      }
      if (!_matchesItemCategory(item.itemName, _selectedCategory)) return false;
      if (uiState.searchQuery.isEmpty) return true;
      final q = uiState.searchQuery.toLowerCase();
      final payer = (item.payerMemberName ?? item.payerMemberId).toLowerCase();
      return item.itemName.toLowerCase().contains(q) ||
          item.receiptNumber.toLowerCase().contains(q) ||
          payer.contains(q);
    }).toList();

    final filteredProcessed = processedBase.where((item) {
      if (_selectedProcessedFilter == 'consumed' &&
          item.processingStatus != InKindProcessingStatus.Consumed) {
        return false;
      }
      if (_selectedProcessedFilter == 'returned' &&
          item.processingStatus != InKindProcessingStatus.Returned) {
        return false;
      }
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: HeritageShellScope.scaffoldBackgroundColor(context),
      appBar: HeritageShellScope.appBarOrNull(
        context,
        const HeritageNavBar(currentRoute: '/clan-assets'),
      ),
      bottomNavigationBar: const HeritageBottomNavBar(
        currentRoute: '/clan-assets',
      ),
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  color: AppColors.surface,
                  padding: EdgeInsets.fromLTRB(
                    isWide ? 20 : 16,
                    14,
                    isWide ? 20 : 16,
                    12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              gradient: AppColors.heroGradient,
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                              border: Border.all(
                                color: AppColors.goldBright,
                                width: 1.2,
                              ),
                            ),
                            child: const Icon(
                              Icons.temple_buddhist,
                              color: AppColors.goldBright,
                              size: 19,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  appTr('Tài sản chung của dòng họ'),
                                  style: TextStyle(
                                    fontFamily: AppTypography.serif,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 18,
                                    color: AppColors.ink,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                                Text(
                                  appTr('TỪ ĐƯỜNG TỔ • ĐỊNH DANH MÃ QR'),
                                  style: AppTypography.mono(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.inkSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (uiState.errorMessage case final message?)
                        ListTile(
                          title: Text(message),
                          trailing: TextButton(
                            onPressed: () => ref
                                .read(contributionUiProvider.notifier)
                                .fetchFromBackend(),
                            child: Text(appTr('Thử lại')),
                          ),
                        ),
                      _buildOverviewStats(uiState, isWide),
                      const SizedBox(height: 12),

                      TextField(
                        controller: _searchController,
                        onChanged: (val) => ref
                            .read(contributionUiProvider.notifier)
                            .setSearchQuery(val),
                        style: const TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 13.5,
                          color: AppColors.ink,
                        ),
                        decoration: InputDecoration(
                          hintText: appTr(
                            'Tìm kiếm tài sản, đồ thờ theo tên hoặc vị trí lưu kho...',
                          ),
                          hintStyle: const TextStyle(color: AppColors.inkMuted),
                          prefixIcon: const Icon(
                            Icons.search,
                            color: AppColors.primary,
                          ),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(
                                    Icons.clear,
                                    color: AppColors.inkSecondary,
                                  ),
                                  onPressed: () {
                                    _searchController.clear();
                                    ref
                                        .read(contributionUiProvider.notifier)
                                        .setSearchQuery('');
                                  },
                                )
                              : null,
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                            borderSide: const BorderSide(
                              color: AppColors.border,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                            borderSide: const BorderSide(
                              color: AppColors.primary,
                              width: 1.5,
                            ),
                          ),
                          filled: true,
                          fillColor: AppColors.surfaceSubtle,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),

                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: _categories.entries.map((entry) {
                            final isSelected = _selectedCategory == entry.key;
                            final count = _getCategoryCount(entry.key, uiState);
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: FilterChip(
                                label: Text('${entry.value} ($count)'),
                                selected: isSelected,
                                onSelected: (_) {
                                  setState(() => _selectedCategory = entry.key);
                                },
                                backgroundColor: AppColors.canvas,
                                selectedColor: AppColors.primary,
                                labelStyle: TextStyle(
                                  fontFamily: AppTypography.sans,
                                  fontSize: 12.5,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? Colors.white
                                      : AppColors.inkSecondary,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.full,
                                  ),
                                  side: BorderSide(
                                    color: isSelected
                                        ? AppColors.primary
                                        : AppColors.border,
                                  ),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                showCheckmark: false,
                              ),
                            );
                          }).toList(),
                        ),
                      ),

                      if (_selectedCategory != 'all' ||
                          uiState.searchQuery.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.goldSoft,
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                            border: Border.all(
                              color: AppColors.gold.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.filter_alt,
                                size: 15,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  appTr(
                                    'Đang lọc theo: ${_categories[_selectedCategory]}${uiState.searchQuery.isNotEmpty ? ' • Từ khóa: "${uiState.searchQuery}"' : ''}',
                                  ),
                                  style: const TextStyle(
                                    fontFamily: AppTypography.sans,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                              InkWell(
                                onTap: () {
                                  _searchController.clear();
                                  ref
                                      .read(contributionUiProvider.notifier)
                                      .setSearchQuery('');
                                  setState(() => _selectedCategory = 'all');
                                },
                                child: Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.close,
                                        size: 14,
                                        color: AppColors.primary,
                                      ),
                                      SizedBox(width: 4),
                                      Text(
                                        appTr('Bỏ lọc'),
                                        style: TextStyle(
                                          fontFamily: AppTypography.sans,
                                          fontSize: 11.5,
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
                      ],
                    ],
                  ),
                ),

                Container(
                  color: AppColors.surfaceSubtle,
                  child: TabBar(
                    controller: _tabController,
                    isScrollable: !isWide,
                    tabAlignment: !isWide
                        ? TabAlignment.start
                        : TabAlignment.fill,
                    labelColor: AppColors.primary,
                    unselectedLabelColor: AppColors.inkSecondary,
                    indicatorColor: AppColors.primary,
                    indicatorWeight: 3,
                    labelStyle: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                    unselectedLabelStyle: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontWeight: FontWeight.w600,
                      fontSize: 12.5,
                    ),
                    tabs: [
                      Tab(
                        icon: const Icon(Icons.inventory, size: 18),
                        text: appTr(
                          'Sổ Tài sản chung Từ Đường (${filteredAssets.length})',
                        ),
                      ),
                      Tab(
                        icon: const Icon(Icons.pending_actions, size: 18),
                        text: appTr(
                          'Hiện Vật Chờ Xử Lý Vòng Đời (${filteredPending.length})',
                        ),
                      ),
                      Tab(
                        icon: const Icon(Icons.history_edu, size: 18),
                        text: appTr(
                          'Lịch sử đã sử dụng & hoàn trả (${processedBase.length})',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildAssetList(filteredAssets, isWide),
            _buildPendingList(filteredPending),
            _buildProcessedList(
              filteredProcessed,
              processedBase,
              uiState,
              isWide,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewStats(ContributionUiState state, bool isWide) {
    final widgets = [
      _statMini(
        appTr('TỔNG SỐ TÀI SẢN'),
        appTr('${state.totalAssetItemCount} hiện vật'),
        Icons.account_balance,
        AppColors.primary,
      ),
      _statMini(
        appTr('TỔNG GIÁ TRỊ QUY ĐỔI ƯỚC TÍNH'),
        currencyFormatter.format(state.totalAssetValue),
        Icons.monetization_on,
        AppColors.emerald,
      ),
      _statMini(
        appTr('HIỆN VẬT LỄ CHỜ NHẬP KHO'),
        appTr('${state.pendingInKindCount} món'),
        Icons.hourglass_bottom,
        AppColors.amber,
      ),
      _statMini(
        appTr('ĐÃ SỬ DỤNG & HOÀN TRẢ'),
        appTr('${state.processedInKindCount} món'),
        Icons.fact_check,
        AppColors.inkSecondary,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 900) {
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < widgets.length; i++) ...[
                  Expanded(child: widgets[i]),
                  if (i < widgets.length - 1) const SizedBox(width: 10),
                ],
              ],
            ),
          );
        }
        return Column(
          children: [
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: widgets[0]),
                  const SizedBox(width: 8),
                  Expanded(child: widgets[1]),
                ],
              ),
            ),
            const SizedBox(height: 8),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: widgets[2]),
                  const SizedBox(width: 8),
                  Expanded(child: widgets[3]),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _statMini(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label.toUpperCase(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                    color: AppColors.inkMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.mono(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Danh sách bảo vật trong kho dòng họ
  Widget _buildAssetList(List<ClanAssetDto> assets, bool isWide) {
    if (assets.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.border),
                ),
                child: const Icon(
                  Icons.inventory_2_outlined,
                  size: 44,
                  color: AppColors.inkMuted,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                appTr('Không tìm thấy tài sản phù hợp'),
                style: TextStyle(
                  fontFamily: AppTypography.serif,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                appTr(
                  'Hãy thử tìm kiếm với từ khóa khác hoặc đặt lại bộ lọc danh mục.',
                ),
                style: TextStyle(
                  fontFamily: AppTypography.sans,
                  color: AppColors.inkSecondary,
                  fontSize: 13,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () {
                  _searchController.clear();
                  ref.read(contributionUiProvider.notifier).setSearchQuery('');
                  setState(() => _selectedCategory = 'all');
                },
                icon: const Icon(Icons.refresh, size: 16),
                label: Text(appTr('Đặt Lại Bộ Lọc')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  minimumSize: const Size(0, 40),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      itemCount: assets.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) => _buildAssetCard(assets[index]),
    );
  }

  Widget _buildAssetCard(ClanAssetDto asset) {
    final uiState = ref.watch(contributionUiProvider);
    final originReceipt = asset.originContributionId != null
        ? uiState.inKindReceipts.cast<InKindElectronicReceiptDto?>().firstWhere(
            (r) => r?.contributionId == asset.originContributionId,
            orElse: () => null,
          )
        : null;
    final donorDisplay =
        asset.originDonorName ??
        (originReceipt != null
            ? appTr(
                '${originReceipt.payerMemberName ?? originReceipt.payerMemberId} (Đóng góp ${originReceipt.eventName})',
              )
            : null);

    return HeritageCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    InkWell(
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: asset.assetId));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              appTr('Đã sao chép mã tài sản: ${asset.assetId}'),
                            ),
                            duration: const Duration(seconds: 2),
                            backgroundColor: AppColors.primary,
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              asset.assetId,
                              style: AppTypography.mono(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.copy,
                              size: 12,
                              color: AppColors.primary,
                            ),
                          ],
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.goldSoft,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        border: Border.all(
                          color: AppColors.gold.withValues(alpha: 0.55),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.verified,
                            size: 12,
                            color: AppColors.goldText,
                          ),
                          SizedBox(width: 4),
                          Text(
                            appTr('Tài sản Từ Đường'),
                            style: TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.goldText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                currencyFormatter.format(asset.assessedValue),
                style: AppTypography.mono(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.emerald,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            asset.assetName,
            style: const TextStyle(
              fontFamily: AppTypography.sans,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.place, size: 16, color: AppColors.primary),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  asset.storageLocation,
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  appTr('Số lượng: ${asset.quantity} ${asset.unit}'),
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ],
          ),
          if (donorDisplay != null) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(
                  Icons.volunteer_activism,
                  size: 14,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    appTr('Đóng góp: $donorDisplay'),
                    style: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const Divider(height: 22, color: AppColors.border),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 8,
            children: [
              if (_canAuditAssets)
                OutlinedButton.icon(
                  onPressed: () => _showAssetAuditModal(asset),
                  icon: const Icon(Icons.edit_calendar, size: 16),
                  label: Text(appTr('Kiểm Kê Hiện Trạng')),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.emerald,
                    side: const BorderSide(color: AppColors.emerald),
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                  ),
                ),
              OutlinedButton.icon(
                onPressed: () => _showAssetAuditHistoryModal(asset),
                icon: const Icon(Icons.history, size: 16),
                label: Text(appTr('Lịch Sử')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.inkSecondary,
                  side: const BorderSide(color: AppColors.borderStrong),
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _showAssetQrDialog(asset),
                icon: const Icon(Icons.qr_code_2, size: 16),
                label: const Text('In Tem QR'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _showOriginReceiptDialog(asset),
                icon: const Icon(Icons.receipt_long, size: 16),
                label: Text(appTr('Xem Phiếu')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.surfaceSubtle,
                  foregroundColor: AppColors.primary,
                  elevation: 0,
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    side: const BorderSide(color: AppColors.border),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Danh sách hiện vật sự kiện chờ phân loại vòng đời
  final _updatingContributions = <String>{};

  Future<bool> _saveLifecycle(
    InKindElectronicReceiptDto item,
    InKindProcessingStatus status, {
    String? storageLocation,
  }) async {
    if (!ref.read(canManageContributionEventProvider(item.eventId)) ||
        !_updatingContributions.add(item.contributionId))
      return false;
    setState(() {});
    try {
      await ref
          .read(contributionUiProvider.notifier)
          .processInKindLifecycle(
            contributionId: item.contributionId,
            targetStatus: status,
            storageLocation: storageLocation,
          );
      if (!mounted) return false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(appTr('Đã lưu trạng thái hiện vật.'))),
      );
      return true;
    } catch (error) {
      if (mounted) {
        showErrorMessageBox(
          context: context,
          title: appTr('Không thể cập nhật hiện vật'),
          error: error,
        );
      }
      return false;
    } finally {
      _updatingContributions.remove(item.contributionId);
      if (mounted) setState(() {});
    }
  }

  bool get _canAuditAssets {
    final session = ref.watch(dualRbacSessionProvider);
    return session.isAdmin || session.isClanHead;
  }

  Widget _buildPendingList(List<InKindElectronicReceiptDto> pendingItems) {
    if (pendingItems.isEmpty) {
      final isFiltered =
          _selectedCategory != 'all' ||
          ref.read(contributionUiProvider).searchQuery.isNotEmpty;
      if (isFiltered) {
        return Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSubtle,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Icon(
                    Icons.filter_list_off,
                    size: 44,
                    color: AppColors.inkMuted,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  appTr('Không tìm thấy hiện vật chờ xử lý phù hợp bộ lọc'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: AppTypography.serif,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  appTr(
                    'Không có hiện vật nào thuộc phân loại "${_categories[_selectedCategory]}" đang chờ phân loại.',
                  ),
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    color: AppColors.inkSecondary,
                    fontSize: 13,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () {
                    _searchController.clear();
                    ref
                        .read(contributionUiProvider.notifier)
                        .setSearchQuery('');
                    setState(() => _selectedCategory = 'all');
                  },
                  icon: const Icon(Icons.refresh, size: 16),
                  label: Text(appTr('Đặt Lại Bộ Lọc')),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    minimumSize: const Size(0, 40),
                  ),
                ),
              ],
            ),
          ),
        );
      }

      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: AppColors.emeraldSoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_outline,
                  size: 48,
                  color: AppColors.emerald,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                appTr('Tất cả hiện vật sự kiện đã được phân loại vòng đời!'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppTypography.serif,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.emerald,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                appTr('Không còn món đồ lễ nào ở trạng thái chờ phân loại.'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppTypography.sans,
                  color: AppColors.inkSecondary,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Container(
          width: double.infinity,
          color: AppColors.surface,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                appTr(
                  'Danh sách hiện vật chờ chốt: ${pendingItems.length} món',
                ),
                style: const TextStyle(
                  fontFamily: AppTypography.sans,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: AppColors.ink,
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _showClosureCheckModal(context),
                icon: const Icon(Icons.verified_outlined, size: 16),
                label: Text(appTr('Kiểm Tra Chốt Sự Kiện')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  textStyle: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: AppColors.border),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: pendingItems.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final item = pendingItems[index];
              return HeritageCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.amberSoft,
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                              border: Border.all(
                                color: AppColors.amber.withValues(alpha: 0.45),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.schedule,
                                  size: 13,
                                  color: AppColors.amber,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  appTr('ĐANG DÂNG LỄ (PENDING)'),
                                  style: AppTypography.mono(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.amber,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            currencyFormatter.format(
                              item.convertedMonetaryValue,
                            ),
                            style: AppTypography.mono(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.amber,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '${item.itemName} (${item.quantity} ${item.unit})',
                      style: const TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      appTr(
                        'Người đóng góp: ${item.payerMemberName ?? item.payerMemberId} • ${item.conversionMethod.displayName}',
                      ),
                      style: const TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                    const Divider(height: 20, color: AppColors.border),
                    if (ref.watch(
                      canManageContributionEventProvider(item.eventId),
                    ))
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed:
                                _updatingContributions.contains(
                                  item.contributionId,
                                )
                                ? null
                                : () => _saveLifecycle(
                                    item,
                                    InKindProcessingStatus.Consumed,
                                  ),
                            icon: const Icon(Icons.restaurant, size: 16),
                            label: Text(appTr('Đã dùng cho sự kiện')),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.inkSecondary,
                              side: const BorderSide(
                                color: AppColors.borderStrong,
                              ),
                              minimumSize: const Size(0, 42),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppRadius.sm,
                                ),
                              ),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed:
                                _updatingContributions.contains(
                                  item.contributionId,
                                )
                                ? null
                                : () => _saveLifecycle(
                                    item,
                                    InKindProcessingStatus.Returned,
                                  ),
                            icon: const Icon(Icons.assignment_return, size: 16),
                            label: Text(appTr('Đã Hoàn Trả Gia Chủ')),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.tealLedger,
                              side: const BorderSide(
                                color: AppColors.tealLedger,
                              ),
                              minimumSize: const Size(0, 42),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppRadius.sm,
                                ),
                              ),
                            ),
                          ),
                          ElevatedButton.icon(
                            onPressed: () => _promptAddToAssetsDialog(item),
                            icon: const Icon(Icons.account_balance, size: 16),
                            label: Text(appTr('Nhập Kho Từ Đường')),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(0, 42),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              elevation: 1,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppRadius.sm,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // Danh sách hiện vật đã xử lý vòng đời (Đã tiêu hao cỗ bàn / Hoàn trả / Nhập kho)
  Widget _buildProcessedList(
    List<InKindElectronicReceiptDto> processedItems,
    List<InKindElectronicReceiptDto> processedBase,
    ContributionUiState state,
    bool isWide,
  ) {
    return Column(
      children: [
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.goldSoft,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(
                    color: AppColors.gold.withValues(alpha: 0.5),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.verified_user,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          style: TextStyle(
                            fontFamily: AppTypography.sans,
                            fontSize: 12.5,
                            color: AppColors.inkSecondary,
                            height: 1.35,
                          ),
                          children: [
                            TextSpan(
                              text: appTr('Lưu Trữ Lịch Sử Vĩnh Viễn: '),
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                            TextSpan(
                              text: appTr(
                                'Mọi hiện vật đóng góp dù đã dùng cho sự kiện hay hoàn trả gia chủ đều được lưu vĩnh viễn trong Sổ cái & CSDL. Công đức gia chủ luôn được bảo toàn và có thể tra cứu phiếu thu bất cứ lúc nào.',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildProcessedFilterChip(
                      appTr('Tất cả lịch sử'),
                      'all',
                      processedBase.length,
                    ),
                    const SizedBox(width: 8),
                    _buildProcessedFilterChip(
                      appTr('Đã dùng cho sự kiện'),
                      'consumed',
                      processedBase
                          .where(
                            (i) =>
                                i.processingStatus ==
                                InKindProcessingStatus.Consumed,
                          )
                          .length,
                      color: AppColors.inkSecondary,
                    ),
                    const SizedBox(width: 8),
                    _buildProcessedFilterChip(
                      appTr('Đã hoàn trả gia chủ'),
                      'returned',
                      processedBase
                          .where(
                            (i) =>
                                i.processingStatus ==
                                InKindProcessingStatus.Returned,
                          )
                          .length,
                      color: AppColors.tealLedger,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: AppColors.border),

        Expanded(
          child: processedItems.isEmpty
              ? Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceSubtle,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.border),
                          ),
                          child: const Icon(
                            Icons.filter_alt_off,
                            size: 44,
                            color: AppColors.inkMuted,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          appTr('Không tìm thấy hiện vật phù hợp bộ lọc'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: AppTypography.serif,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _selectedCategory != 'all'
                              ? appTr(
                                  'Không có hiện vật nào thuộc danh mục "${_categories[_selectedCategory]}" trong mục này.',
                                )
                              : appTr(
                                  'Chưa có hiện vật nào ở nhóm xử lý đã chọn.',
                                ),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: AppTypography.sans,
                            color: AppColors.inkSecondary,
                            fontSize: 13,
                          ),
                        ),
                        if (_selectedCategory != 'all' ||
                            _selectedProcessedFilter != 'all' ||
                            state.searchQuery.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          OutlinedButton.icon(
                            onPressed: () {
                              _searchController.clear();
                              ref
                                  .read(contributionUiProvider.notifier)
                                  .setSearchQuery('');
                              setState(() {
                                _selectedCategory = 'all';
                                _selectedProcessedFilter = 'all';
                              });
                            },
                            icon: const Icon(Icons.refresh, size: 16),
                            label: Text(appTr('Xem Tất Cả Lịch Sử')),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              side: const BorderSide(color: AppColors.primary),
                              minimumSize: const Size(0, 40),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                  itemCount: processedItems.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) =>
                      _buildProcessedItemCard(processedItems[index]),
                ),
        ),
      ],
    );
  }

  Widget _buildProcessedFilterChip(
    String label,
    String key,
    int count, {
    Color color = AppColors.primary,
  }) {
    final isSelected = _selectedProcessedFilter == key;
    return FilterChip(
      label: Text('$label ($count)'),
      selected: isSelected,
      onSelected: (_) {
        setState(() => _selectedProcessedFilter = key);
      },
      backgroundColor: AppColors.canvas,
      selectedColor: color,
      labelStyle: TextStyle(
        fontFamily: AppTypography.sans,
        fontSize: 12.5,
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
        color: isSelected ? Colors.white : AppColors.inkSecondary,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.full),
        side: BorderSide(color: isSelected ? color : AppColors.border),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      showCheckmark: false,
    );
  }

  Widget _buildProcessedItemCard(InKindElectronicReceiptDto item) {
    IconData statusIcon;
    String statusTitle;
    Color statusColor;
    Color statusBg;

    switch (item.processingStatus) {
      case InKindProcessingStatus.Consumed:
        statusIcon = Icons.restaurant;
        statusTitle = appTr('ĐÃ DÙNG CHO SỰ KIỆN');
        statusColor = AppColors.inkSecondary;
        statusBg = AppColors.surfaceSubtle;
        break;
      case InKindProcessingStatus.Returned:
        statusIcon = Icons.assignment_return;
        statusTitle = appTr('ĐÃ HOÀN TRẢ GIA CHỦ');
        statusColor = AppColors.tealLedger;
        statusBg = AppColors.emeraldSoft;
        break;
      case InKindProcessingStatus.AddedToCommonAssets:
        statusIcon = Icons.account_balance;
        statusTitle = appTr('ĐÃ NHẬP TÀI SẢN CHUNG TỪ ĐƯỜNG');
        statusColor = AppColors.primary;
        statusBg = AppColors.primarySoft;
        break;
      case InKindProcessingStatus.Pending:
        statusIcon = Icons.schedule;
        statusTitle = appTr('CHỜ XỬ LÝ');
        statusColor = AppColors.amber;
        statusBg = AppColors.amberSoft;
        break;
    }

    final dateStr = item.contributionDate != null
        ? DateFormat('dd/MM/yyyy HH:mm').format(item.contributionDate!)
        : appTr('Chưa rõ ngày');

    final statusAndReceiptBadges = Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: statusBg,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            border: Border.all(color: statusColor.withValues(alpha: 0.35)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(statusIcon, size: 13, color: statusColor),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  statusTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
        ),
        InkWell(
          onTap: () {
            Clipboard.setData(ClipboardData(text: item.receiptNumber));
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  appTr('Đã sao chép mã phiếu: ${item.receiptNumber}'),
                ),
                duration: const Duration(seconds: 2),
                backgroundColor: AppColors.primary,
              ),
            );
          },
          borderRadius: BorderRadius.circular(4),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  item.receiptNumber,
                  style: AppTypography.mono(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkSecondary,
                  ),
                ),
                const SizedBox(width: 3),
                const Icon(Icons.copy, size: 10, color: AppColors.inkSecondary),
              ],
            ),
          ),
        ),
      ],
    );

    final amountText = Text(
      currencyFormatter.format(item.convertedMonetaryValue),
      style: AppTypography.mono(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: AppColors.emerald,
      ),
    );

    return HeritageCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, cardBox) {
              if (cardBox.maxWidth >= 460) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: statusAndReceiptBadges),
                    const SizedBox(width: 8),
                    amountText,
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  statusAndReceiptBadges,
                  const SizedBox(height: 6),
                  Align(alignment: Alignment.centerRight, child: amountText),
                ],
              );
            },
          ),
          const SizedBox(height: 10),
          Text(
            '${item.itemName} (${item.quantity} ${item.unit})',
            style: const TextStyle(
              fontFamily: AppTypography.sans,
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              const Icon(Icons.person, size: 15, color: AppColors.primary),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  appTr(
                    'Đóng góp: ${item.payerMemberName ?? item.payerMemberId} • ${item.conversionMethod.displayName}',
                  ),
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.access_time,
                size: 13,
                color: AppColors.inkMuted,
              ),
              const SizedBox(width: 4),
              Text(
                dateStr,
                style: AppTypography.mono(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppColors.inkMuted,
                ),
              ),
            ],
          ),
          if (item.processingStatus == InKindProcessingStatus.Consumed) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.surfaceSubtle,
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, size: 14, color: AppColors.inkMuted),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      appTr(
                        'Hiện vật đã được dùng cho lễ cúng tế & cỗ bàn thụ lộc. Công đức gia chủ được lưu trữ vĩnh viễn trên Sổ cái.',
                      ),
                      style: TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 11.5,
                        color: AppColors.inkSecondary,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const Divider(height: 20, color: AppColors.border),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              ElevatedButton.icon(
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (_) =>
                        ElectronicReceiptDialog(inKindReceipt: item),
                  );
                },
                icon: const Icon(Icons.receipt_long, size: 16),
                label: Text(appTr('Xem Phiếu Thu Điện Tử')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  elevation: 0,
                  textStyle: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _promptAddToAssetsDialog(InKindElectronicReceiptDto item) {
    final locationCtrl = TextEditingController(
      text: appTr('Gian thờ chính - Nhà thờ tổ đại gia tộc'),
    );

    final locationPresets = [
      appTr('Gian thờ chính - Nhà thờ tổ'),
      appTr('Hậu cung từ đường'),
      appTr('Tủ tài sản số 1'),
      appTr('Nhà bia tổ dòng họ'),
    ];

    showTextEditingDialog<void>(
      context: context,
      controllers: [locationCtrl],
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          title: Row(
            children: [
              Icon(Icons.temple_buddhist, color: AppColors.primary, size: 24),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  appTr('Nhập Tài sản chung Từ Đường'),
                  style: TextStyle(
                    fontFamily: AppTypography.serif,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.itemName,
                        style: const TextStyle(
                          fontFamily: AppTypography.sans,
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        appTr(
                          'Số lượng: ${item.quantity} ${item.unit} • Định giá: ${currencyFormatter.format(item.convertedMonetaryValue)}',
                        ),
                        style: const TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 12.5,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                      if (item.payerMemberName != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          appTr('Đóng góp: ${item.payerMemberName}'),
                          style: const TextStyle(
                            fontFamily: AppTypography.sans,
                            fontSize: 12,
                            color: AppColors.inkSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  appTr('Chọn nhanh vị trí lưu kho:'),
                  style: TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: locationPresets.map((loc) {
                    final isCurrent = locationCtrl.text == loc;
                    return ActionChip(
                      label: Text(
                        loc,
                        style: TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 11.5,
                          color: isCurrent
                              ? AppColors.primary
                              : AppColors.inkSecondary,
                          fontWeight: isCurrent
                              ? FontWeight.w700
                              : FontWeight.normal,
                        ),
                      ),
                      backgroundColor: isCurrent
                          ? AppColors.primarySoft
                          : AppColors.surfaceSubtle,
                      side: BorderSide(
                        color: isCurrent ? AppColors.primary : AppColors.border,
                      ),
                      onPressed: () {
                        setDialogState(() => locationCtrl.text = loc);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: locationCtrl,
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 13.5,
                    color: AppColors.ink,
                  ),
                  decoration: InputDecoration(
                    labelText: appTr('Vị trí lưu kho chi tiết *'),
                    labelStyle: TextStyle(color: AppColors.inkSecondary),
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.of(ctx).pop(),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              child: Text(appTr('Hủy')),
            ),
            ElevatedButton.icon(
              onPressed: () async {
                final location = locationCtrl.text.trim();
                if (location.isEmpty) {
                  showErrorMessageBox(
                    context: ctx,
                    error: appTr('Vui lòng nhập vị trí lưu trữ hiện vật.'),
                  );
                  return;
                }
                final saved = await _saveLifecycle(
                  item,
                  InKindProcessingStatus.AddedToCommonAssets,
                  storageLocation: location,
                );
                if (saved && ctx.mounted) Navigator.of(ctx).pop();
              },
              icon: const Icon(Icons.check, size: 16),
              label: Text(appTr('Xác Nhận Nhập Kho')),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(horizontal: 18),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _printAssetLabels(ClanAssetDto asset, List<String> codes) async {
    try {
      await ContributionPdfService.printAssetLabels(asset.assetName, codes);
    } catch (error) {
      if (!mounted) return;
      await showErrorMessageBox(
        context: context,
        error: error,
        title: appTr('Không thể in tem QR'),
      );
    }
  }

  void _showAssetQrDialog(ClanAssetDto asset) {
    int selectedItemIndex = 1;
    final totalItems = asset.quantity > 0 ? asset.quantity : 1;
    final clanName = ref.read(clanBankingInfoProvider).value?.clanName;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final isMultiple = totalItems > 1;
          String tagCode(int index) => isMultiple
              ? '${asset.assetId} - #${index.toString().padLeft(2, '0')}'
              : asset.assetId;
          final itemTagCode = tagCode(selectedItemIndex);

          return AlertDialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              side: const BorderSide(color: AppColors.gold, width: 2),
            ),
            title: Row(
              children: [
                const Icon(
                  Icons.qr_code_scanner,
                  color: AppColors.primary,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isMultiple
                        ? appTr('TEM QR ĐỊNH DANH TỪNG VẬT PHẨM')
                        : appTr('TEM QR ĐỊNH DANH TÀI SẢN'),
                    style: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                if (isMultiple)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.goldSoft,
                      borderRadius: BorderRadius.circular(AppRadius.full),
                      border: Border.all(color: AppColors.gold),
                    ),
                    child: Text(
                      appTr('Bộ $totalItems vật phẩm'),
                      style: const TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.amber,
                      ),
                    ),
                  ),
              ],
            ),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (isMultiple) ...[
                      Container(
                        padding: const EdgeInsets.all(10),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: AppColors.goldSoft,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          border: Border.all(
                            color: AppColors.gold.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.info_outline,
                              size: 16,
                              color: AppColors.goldText,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                appTr(
                                  'Hiện vật này gồm $totalItems món vật lý riêng biệt. Mỗi món bắt buộc dán 1 tem decal QR độc lập (#1 đến #$totalItems) để thủ từ quét kiểm kê tại chỗ.',
                                ),
                                style: const TextStyle(
                                  fontFamily: AppTypography.sans,
                                  fontSize: 11.5,
                                  color: AppColors.ink,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        appTr('CHỌN VẬT PHẨM XEM TRƯỚC TEM:'),
                        style: TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.inkMuted,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: List.generate(totalItems, (index) {
                          final itemNum = index + 1;
                          final isSelected = itemNum == selectedItemIndex;
                          return InkWell(
                            onTap: () {
                              setDialogState(() {
                                selectedItemIndex = itemNum;
                              });
                            },
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.surface,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.sm,
                                ),
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.primary
                                      : AppColors.borderStrong,
                                  width: isSelected ? 1.5 : 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.label_important_outline,
                                    size: 13,
                                    color: isSelected
                                        ? Colors.white
                                        : AppColors.inkSecondary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    appTr('Vật phẩm #$itemNum'),
                                    style: TextStyle(
                                      fontFamily: AppTypography.sans,
                                      fontSize: 12,
                                      fontWeight: isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: isSelected
                                          ? Colors.white
                                          : AppColors.ink,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 14),
                    ],
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: AppColors.gold, width: 1.5),
                        boxShadow: AppShadows.cardShadow,
                      ),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.only(bottom: 8),
                            decoration: const BoxDecoration(
                              border: Border(
                                bottom: BorderSide(color: AppColors.border),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    clanName?.toUpperCase() ??
                                        appTr('TÀI SẢN CHUNG'),
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: AppTypography.sans,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceSubtle,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    appTr('TEM DECAL BẠC 50x30'),
                                    style: TextStyle(
                                      fontFamily: AppTypography.sans,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.goldText,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          QrImageView(
                            data: itemTagCode,
                            size: 130,
                            backgroundColor: Colors.white,
                          ),
                          const SizedBox(height: 6),
                          InkWell(
                            onTap: () {
                              Clipboard.setData(
                                ClipboardData(text: itemTagCode),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    appTr('Đã sao chép mã tem: $itemTagCode'),
                                  ),
                                  duration: const Duration(seconds: 2),
                                  backgroundColor: AppColors.primary,
                                ),
                              );
                            },
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      itemTagCode,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.mono(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Icon(
                                    Icons.copy,
                                    size: 14,
                                    color: AppColors.primary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            asset.assetName,
                            style: const TextStyle(
                              fontFamily: AppTypography.sans,
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              color: AppColors.ink,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          if (isMultiple) ...[
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primarySoft,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.sm,
                                ),
                              ),
                              child: Text(
                                appTr(
                                  'Vật phẩm #$selectedItemIndex / $totalItems trong bộ',
                                ),
                                style: const TextStyle(
                                  fontFamily: AppTypography.sans,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 4),
                          Text(
                            appTr('Vị trí: ${asset.storageLocation}'),
                            style: const TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 11.5,
                              color: AppColors.inkSecondary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      appTr(
                        'Tem mã QR decal bạc chống ẩm mốc (khổ tiêu chuẩn 50x30mm), dán trực tiếp tại đế hoặc khung hiện vật phục vụ công tác kiểm kê định kỳ.',
                      ),
                      style: TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 11,
                        color: AppColors.inkSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              OutlinedButton(
                onPressed: () => Navigator.of(ctx).pop(),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                child: Text(appTr('Đóng')),
              ),
              if (isMultiple)
                OutlinedButton.icon(
                  onPressed: () => _printAssetLabels(asset, [itemTagCode]),
                  icon: const Icon(Icons.print_outlined, size: 16),
                  label: Text(appTr('In Lẻ Tem #$selectedItemIndex')),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                icon: const Icon(Icons.print, size: 16),
                label: Text(
                  isMultiple
                      ? appTr('In Cả Bộ $totalItems Tem Decal')
                      : appTr('In Tem QR (Khổ 50x30mm)'),
                ),
                onPressed: () => _printAssetLabels(
                  asset,
                  List.generate(totalItems, (index) => tagCode(index + 1)),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showOriginReceiptDialog(ClanAssetDto asset) async {
    final contributionId = asset.originContributionId;
    if (contributionId == null || contributionId.isEmpty) {
      await showWarningMessageBox(
        context: context,
        title: appTr('Chưa có phiếu gốc'),
        message: appTr(
          'Tài sản này chưa liên kết với một khoản đóng góp hiện vật.',
        ),
      );
      return;
    }
    try {
      final response = await ref
          .read(dioClientProvider)
          .get('contributions/in-kind/${Uri.encodeComponent(contributionId)}');
      final receipt = ApiResponse.requireData(
        response.data,
        InKindElectronicReceiptDto.fromJson,
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (_) => ElectronicReceiptDialog(inKindReceipt: receipt),
      );
    } catch (error) {
      if (!mounted) return;
      await showErrorMessageBox(
        context: context,
        title: appTr('Không thể tải phiếu thu gốc'),
        error: error,
      );
    }
  }

  void _showAssetAuditModal(ClanAssetDto asset) {
    final isMultiple = asset.quantity > 1;
    final qtyCtrl = TextEditingController(text: asset.quantity.toString());
    final locCtrl = TextEditingController(text: asset.storageLocation);
    final notesCtrl = TextEditingController();
    String condition = appTr('Tốt (Good)');
    bool isSubmitting = false;

    // Phân loại chi tiết từng món khi số lượng > 1
    int goodCount = asset.quantity;
    int repairCount = 0;
    int damagedCount = 0;
    int lostCount = 0;
    int liquidatedCount = 0;
    Set<int> selectedAffectedItems = {1};

    showTextEditingDialog<void>(
      context: context,
      controllers: [qtyCtrl, locCtrl, notesCtrl],
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final totalAllocated =
              goodCount +
              repairCount +
              damagedCount +
              lostCount +
              liquidatedCount;
          final currentActualStock = goodCount + repairCount + damagedCount;
          final totalIssues =
              repairCount + damagedCount + lostCount + liquidatedCount;

          return AlertDialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(
                    color: AppColors.emeraldSoft,
                    borderRadius: BorderRadius.all(Radius.circular(8)),
                  ),
                  child: const Icon(
                    Icons.inventory,
                    color: AppColors.emerald,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        appTr('Kiểm Kê Tài Sản Định Kỳ'),
                        style: TextStyle(
                          fontFamily: AppTypography.serif,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      Text(
                        isMultiple
                            ? appTr(
                                'Phân bổ chi tiết hiện trạng cho từng vật phẩm trong bộ',
                              )
                            : appTr(
                                'Dành cho Trưởng tộc & Thủ quỹ cập nhật hiện trạng',
                              ),
                        style: const TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 11.5,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 500),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            asset.assetName,
                            style: const TextStyle(
                              fontFamily: AppTypography.sans,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: AppColors.ink,
                            ),
                          ),
                          Text(
                            appTr(
                              'Mã: ${asset.assetId} • Định mức ghi nhận ban đầu: ${asset.quantity} ${asset.unit}',
                            ),
                            style: const TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 12.5,
                              color: AppColors.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (isMultiple) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceSubtle,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    appTr('PHÂN LOẠI HIỆN TRẠNG TỪNG MÓN:'),
                                    style: TextStyle(
                                      fontFamily: AppTypography.sans,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: totalAllocated == asset.quantity
                                        ? AppColors.emeraldSoft
                                        : AppColors.dangerSoft,
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.full,
                                    ),
                                  ),
                                  child: Text(
                                    appTr(
                                      'Khớp: $totalAllocated / ${asset.quantity} ${asset.unit}',
                                    ),
                                    style: TextStyle(
                                      fontFamily: AppTypography.sans,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: totalAllocated == asset.quantity
                                          ? AppColors.emerald
                                          : AppColors.danger,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 16, color: AppColors.border),
                            _buildConditionCounterRow(
                              label: appTr('Tốt - Nguyên vẹn'),
                              color: AppColors.emerald,
                              count: goodCount,
                              unit: asset.unit,
                              onMinus: goodCount > 0
                                  ? () => setModalState(() => goodCount--)
                                  : null,
                              onPlus: totalAllocated < asset.quantity
                                  ? () => setModalState(() => goodCount++)
                                  : null,
                            ),
                            const SizedBox(height: 6),
                            _buildConditionCounterRow(
                              label: appTr('Cần bảo dưỡng / lau men'),
                              color: AppColors.amber,
                              count: repairCount,
                              unit: asset.unit,
                              onMinus: repairCount > 0
                                  ? () => setModalState(() => repairCount--)
                                  : null,
                              onPlus: totalAllocated < asset.quantity
                                  ? () => setModalState(() => repairCount++)
                                  : null,
                            ),
                            const SizedBox(height: 6),
                            _buildConditionCounterRow(
                              label: appTr('Hư hỏng nhẹ / mẻ nứt'),
                              color: AppColors.goldText,
                              count: damagedCount,
                              unit: asset.unit,
                              onMinus: damagedCount > 0
                                  ? () => setModalState(() => damagedCount--)
                                  : null,
                              onPlus: totalAllocated < asset.quantity
                                  ? () => setModalState(() => damagedCount++)
                                  : null,
                            ),
                            const SizedBox(height: 6),
                            _buildConditionCounterRow(
                              label: appTr('Thất lạc / Không thấy'),
                              color: AppColors.danger,
                              count: lostCount,
                              unit: asset.unit,
                              onMinus: lostCount > 0
                                  ? () => setModalState(() => lostCount--)
                                  : null,
                              onPlus: totalAllocated < asset.quantity
                                  ? () => setModalState(() => lostCount++)
                                  : null,
                            ),
                            const SizedBox(height: 6),
                            _buildConditionCounterRow(
                              label: appTr('Đề xuất thanh lý'),
                              color: AppColors.inkSecondary,
                              count: liquidatedCount,
                              unit: asset.unit,
                              onMinus: liquidatedCount > 0
                                  ? () => setModalState(() => liquidatedCount--)
                                  : null,
                              onPlus: totalAllocated < asset.quantity
                                  ? () => setModalState(() => liquidatedCount++)
                                  : null,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (totalIssues > 0) ...[
                        Builder(
                          builder: (context) {
                            String issueTitle;
                            Color issueColor;
                            if (repairCount > 0 &&
                                damagedCount == 0 &&
                                lostCount == 0 &&
                                liquidatedCount == 0) {
                              issueTitle = appTr(
                                'CHỈ ĐỊNH VẬT PHẨM CẦN BẢO DƯỠNG / LAU MEN (ĐÃ CHỌN ${selectedAffectedItems.length}/$repairCount MÓN):',
                              );
                              issueColor = AppColors.amber;
                            } else if (damagedCount > 0 &&
                                repairCount == 0 &&
                                lostCount == 0 &&
                                liquidatedCount == 0) {
                              issueTitle = appTr(
                                'CHỈ ĐỊNH VẬT PHẨM HƯ HỎNG NHẸ / MẺ NỨT (ĐÃ CHỌN ${selectedAffectedItems.length}/$damagedCount MÓN):',
                              );
                              issueColor = AppColors.goldText;
                            } else if (lostCount > 0 &&
                                repairCount == 0 &&
                                damagedCount == 0 &&
                                liquidatedCount == 0) {
                              issueTitle = appTr(
                                'CHỈ ĐỊNH VẬT PHẨM THẤT LẠC / KHÔNG THẤY (ĐÃ CHỌN ${selectedAffectedItems.length}/$lostCount MÓN):',
                              );
                              issueColor = AppColors.danger;
                            } else if (liquidatedCount > 0 &&
                                repairCount == 0 &&
                                damagedCount == 0 &&
                                lostCount == 0) {
                              issueTitle = appTr(
                                'CHỈ ĐỊNH VẬT PHẨM ĐỀ XUẤT THANH LÝ (ĐÃ CHỌN ${selectedAffectedItems.length}/$liquidatedCount MÓN):',
                              );
                              issueColor = AppColors.inkSecondary;
                            } else {
                              issueTitle = appTr(
                                'CHỈ ĐỊNH VẬT PHẨM BỊ ẢNH HƯỞNG (ĐÃ CHỌN ${selectedAffectedItems.length}/$totalIssues MÓN):',
                              );
                              issueColor = AppColors.inkSecondary;
                            }

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        issueTitle,
                                        style: TextStyle(
                                          fontFamily: AppTypography.sans,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: issueColor,
                                        ),
                                      ),
                                    ),
                                    if (selectedAffectedItems.isNotEmpty)
                                      TextButton(
                                        onPressed: () => setModalState(
                                          () => selectedAffectedItems.clear(),
                                        ),
                                        style: TextButton.styleFrom(
                                          padding: EdgeInsets.zero,
                                          minimumSize: const Size(50, 24),
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                        ),
                                        child: Text(
                                          appTr('Bỏ chọn tất cả'),
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            color: AppColors.danger,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  appTr(
                                    '💡 Đang có $totalIssues vật phẩm không ở tình trạng "Tốt". Chọn đúng $totalIssues tem tương ứng (các tem còn lại là Tốt - Nguyên vẹn).',
                                  ),
                                  style: const TextStyle(
                                    fontFamily: AppTypography.sans,
                                    fontSize: 10.5,
                                    color: AppColors.inkMuted,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: List.generate(asset.quantity, (idx) {
                            final itemNo = idx + 1;
                            final isSelected = selectedAffectedItems.contains(
                              itemNo,
                            );
                            return FilterChip(
                              label: Text(
                                appTr('Vật phẩm #$itemNo (tem #0$itemNo)'),
                              ),
                              selected: isSelected,
                              selectedColor: AppColors.primarySoft,
                              checkmarkColor: AppColors.primary,
                              labelStyle: TextStyle(
                                fontFamily: AppTypography.sans,
                                fontSize: 11.5,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.normal,
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.ink,
                              ),
                              onSelected: (selected) {
                                if (selected) {
                                  if (totalIssues > 0 &&
                                      selectedAffectedItems.length >=
                                          totalIssues) {
                                    showWarningMessageBox(
                                      context: ctx,
                                      title: appTr(
                                        'Giới Hạn Chọn Tem Vật Phẩm',
                                      ),
                                      message: appTr(
                                        'Bạn chỉ có thể chọn tối đa $totalIssues vật phẩm ứng với số lượng đã phân loại cần bảo dưỡng/hư hỏng ở trên.\n\nNếu muốn đổi sang món khác, vui lòng bỏ chọn bớt tem hiện tại!',
                                      ),
                                    );
                                    return;
                                  }
                                  setModalState(() {
                                    selectedAffectedItems.add(itemNo);
                                  });
                                } else {
                                  setModalState(() {
                                    selectedAffectedItems.remove(itemNo);
                                  });
                                }
                              },
                            );
                          }),
                        ),
                        const SizedBox(height: 14),
                      ],
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.emeraldSoft,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          border: Border.all(
                            color: AppColors.emerald.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.check_circle_outline,
                              size: 16,
                              color: AppColors.emerald,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                appTr(
                                  'Số lượng còn thực tế trong kho: $currentActualStock ${asset.unit}',
                                ),
                                style: const TextStyle(
                                  fontFamily: AppTypography.sans,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.emerald,
                                ),
                              ),
                            ),
                            if (lostCount + liquidatedCount > 0) ...[
                              const SizedBox(width: 8),
                              Text(
                                appTr(
                                  '(Hao hụt: ${lostCount + liquidatedCount})',
                                ),
                                style: const TextStyle(
                                  fontFamily: AppTypography.sans,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.danger,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ] else ...[
                      Text(
                        appTr('Số lượng thực tế kiểm đếm *'),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: qtyCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setModalState(() {}),
                        decoration: InputDecoration(
                          suffixText: asset.unit,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        appTr('Tình trạng hiện vật *'),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
                        borderRadius: AppTheme.dropdownBorderRadius,
                        dropdownColor: AppColors.surface,
                        style: AppTheme.dropdownTextStyle,
                        icon: AppTheme.dropdownIcon,
                        isExpanded: true,
                        initialValue: condition,
                        decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                        items: [
                          DropdownMenuItem(
                            value: appTr('Tốt (Good)'),
                            child: Text(appTr('Tốt - Nguyên vẹn (Good)')),
                          ),
                          DropdownMenuItem(
                            value: appTr('Cần bảo dưỡng (NeedsRepair)'),
                            child: Text(
                              appTr('Cần bảo dưỡng / lau bóng (NeedsRepair)'),
                            ),
                          ),
                          DropdownMenuItem(
                            value: appTr('Hư hỏng (Damaged)'),
                            child: Text(appTr('Hư hỏng nhẹ (Damaged)')),
                          ),
                          DropdownMenuItem(
                            value: appTr('Thất lạc (Lost)'),
                            child: Text(
                              appTr('Thất lạc / Không tìm thấy (Lost)'),
                            ),
                          ),
                          DropdownMenuItem(
                            value: appTr('Thanh lý (Liquidated)'),
                            child: Text(appTr('Đề xuất thanh lý (Liquidated)')),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setModalState(() {
                              condition = val;
                              if (val.contains('Lost') ||
                                  val.contains('Liquidated')) {
                                qtyCtrl.text = '0';
                              } else if (qtyCtrl.text == '0' &&
                                  asset.quantity > 0) {
                                qtyCtrl.text = asset.quantity.toString();
                              }
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 14),
                    ],
                    Text(
                      appTr('Vị trí lưu trữ hiện tại'),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: locCtrl,
                      decoration: InputDecoration(
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      appTr('Ghi chú đợt kiểm kê'),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: notesCtrl,
                      maxLines: 2,
                      decoration: InputDecoration(
                        hintText: isMultiple
                            ? (selectedAffectedItems.isNotEmpty
                                  ? appTr(
                                      'VD: Vật phẩm #${(selectedAffectedItems.toList()..sort()).join(", #")} bị mẻ viền men, đã gửi xưởng phục chế...',
                                    )
                                  : appTr(
                                      'VD: Nhập chi tiết các vật phẩm cần phục chế, kiểm tra...',
                                    ))
                            : appTr(
                                'VD: Kiểm kê định kỳ rằm tháng Giêng, đồ đồng sáng bóng...',
                              ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        contentPadding: const EdgeInsets.all(10),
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
              ElevatedButton.icon(
                onPressed: isSubmitting
                    ? null
                    : () async {
                        int finalActualQty;
                        String finalConditionStatus;
                        String finalNotes = notesCtrl.text.trim();

                        if (isMultiple) {
                          if (totalAllocated != asset.quantity) {
                            showWarningMessageBox(
                              context: ctx,
                              title: appTr('Số Lượng Chưa Khớp'),
                              message: appTr(
                                'Tổng số lượng phân bổ ($totalAllocated ${asset.unit}) phải bằng đúng định mức ban đầu của hiện vật (${asset.quantity} ${asset.unit})!',
                              ),
                            );
                            return;
                          }

                          if (totalIssues > 0 &&
                              selectedAffectedItems.length != totalIssues) {
                            showWarningMessageBox(
                              context: ctx,
                              title: appTr('Chưa Chọn Đủ Tem Vật Phẩm'),
                              message: appTr(
                                'Bạn đã phân loại $totalIssues vật phẩm không ở tình trạng "Tốt", nhưng hiện tại mới chỉ định ${selectedAffectedItems.length} tem.\n\nVui lòng bấm chọn đúng $totalIssues tem vật phẩm tương ứng trước khi lưu kết quả!',
                              ),
                            );
                            return;
                          }

                          finalActualQty = currentActualStock;
                          final List<String> statusParts = [];
                          if (goodCount > 0)
                            statusParts.add(appTr('$goodCount Tốt'));
                          if (repairCount > 0) {
                            statusParts.add(
                              appTr('$repairCount Cần bảo dưỡng'),
                            );
                          }
                          if (damagedCount > 0) {
                            statusParts.add(appTr('$damagedCount Hư hỏng'));
                          }
                          if (lostCount > 0) {
                            statusParts.add(appTr('$lostCount Thất lạc'));
                          }
                          if (liquidatedCount > 0) {
                            statusParts.add(appTr('$liquidatedCount Thanh lý'));
                          }
                          finalConditionStatus = appTr(
                            'Phân loại: ${statusParts.join(', ')}',
                          );

                          if (totalIssues > 0) {
                            final sortedItems = selectedAffectedItems.toList()
                              ..sort();
                            final itemsLabel = sortedItems.isNotEmpty
                                ? sortedItems
                                      .map((n) => '#$n (tem #0$n)')
                                      .join(', ')
                                : appTr('chưa chỉ định số tem cụ thể');
                            final prefix = appTr('[Vật phẩm: $itemsLabel]: ');
                            if (!finalNotes.startsWith(appTr('[Vật phẩm:')) &&
                                finalNotes.isNotEmpty) {
                              finalNotes = '$prefix$finalNotes';
                            } else if (finalNotes.isEmpty) {
                              finalNotes = sortedItems.isNotEmpty
                                  ? appTr(
                                      'Vật phẩm $itemsLabel có hiện trạng cần theo dõi / bảo dưỡng.',
                                    )
                                  : appTr(
                                      'Có vật phẩm trong bộ cần theo dõi / bảo dưỡng.',
                                    );
                            }
                          }
                        } else {
                          final parsedQty = int.tryParse(qtyCtrl.text.trim());
                          if (parsedQty == null || parsedQty < 0) {
                            showWarningMessageBox(
                              context: ctx,
                              title: appTr('Số Lượng Không Hợp Lệ'),
                              message: appTr(
                                'Vui lòng nhập số lượng kiểm đếm thực tế hợp lệ!',
                              ),
                            );
                            return;
                          }

                          if ((condition.contains('Lost') ||
                                  condition.contains('Liquidated')) &&
                              parsedQty >= asset.quantity &&
                              asset.quantity > 0) {
                            showWarningMessageBox(
                              context: ctx,
                              title: appTr('Số Lượng Không Hợp Lệ'),
                              message: appTr(
                                'Đang chọn "$condition", số lượng kiểm đếm thực tế phải giảm bớt so với định mức ban đầu (${asset.quantity} ${asset.unit})!',
                              ),
                            );
                            return;
                          }
                          finalActualQty = parsedQty;
                          finalConditionStatus = condition;
                        }

                        final location = locCtrl.text.trim();
                        if (location.isEmpty) {
                          showWarningMessageBox(
                            context: ctx,
                            title: appTr('Thiếu vị trí lưu trữ'),
                            message: appTr(
                              'Vui lòng nhập vị trí lưu trữ hiện vật.',
                            ),
                          );
                          return;
                        }
                        setModalState(() {
                          isSubmitting = true;
                        });

                        try {
                          await ref
                              .read(contributionUiProvider.notifier)
                              .auditClanAsset(
                                assetId: asset.assetId,
                                actualQuantity: finalActualQty,
                                conditionStatus: finalConditionStatus,
                                storageLocation: location,
                                notes: finalNotes,
                              );

                          if (mounted && ctx.mounted) {
                            Navigator.of(ctx).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  appTr(
                                    'Đã cập nhật kết quả kiểm kê cho "${asset.assetName}" thành công!',
                                  ),
                                ),
                                backgroundColor: AppColors.emerald,
                              ),
                            );
                          }
                        } catch (e) {
                          setModalState(() {
                            isSubmitting = false;
                          });
                          if (ctx.mounted) {
                            showErrorMessageBox(
                              context: ctx,
                              title: appTr('Lỗi Cập Nhật Kiểm Kê'),
                              error: e,
                            );
                          }
                        }
                      },
                icon: isSubmitting
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.check, size: 16),
                label: Text(appTr('Lưu Kết Quả Kiểm Kê')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.emerald,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildConditionCounterRow({
    required String label,
    required Color color,
    required int count,
    required String unit,
    required VoidCallback? onMinus,
    required VoidCallback? onPlus,
  }) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: AppTypography.sans,
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.ink,
            ),
          ),
        ),
        IconButton(
          onPressed: onMinus,
          icon: const Icon(Icons.remove_circle_outline, size: 18),
          color: onMinus != null ? AppColors.inkSecondary : AppColors.border,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 42),
          child: Text(
            '$count $unit',
            textAlign: TextAlign.center,
            style: AppTypography.mono(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ),
        IconButton(
          onPressed: onPlus,
          icon: const Icon(Icons.add_circle_outline, size: 18),
          color: onPlus != null ? AppColors.emerald : AppColors.border,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
        ),
      ],
    );
  }

  Widget _buildAssetAuditHistoryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            flex: 4,
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: AppTypography.sans,
                fontSize: 12,
                color: AppColors.inkSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontFamily: AppTypography.sans,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Xem lịch sử kiểm kê tài sản (US-52, Task #184)
  void _showAssetAuditHistoryModal(ClanAssetDto asset) {
    final session = ref.read(dualRbacSessionProvider);
    final canAudit = session.isAdmin || session.isClanHead;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        title: Row(
          children: [
            const Icon(Icons.history, color: AppColors.primary, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                appTr('Lịch Sử Kiểm Kê: ${asset.assetName}'),
                style: const TextStyle(
                  fontFamily: AppTypography.serif,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520, maxHeight: 520),
          child: SingleChildScrollView(
            child: SizedBox(
              width: double.maxFinite,
              child: Consumer(
                builder: (context, ref, _) {
                  final auditsAsync = ref.watch(
                    clanAssetAuditsProvider(asset.assetId),
                  );
                  return auditsAsync.when(
                    loading: () => const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    error: (e, _) => Center(
                      child: Text(
                        appTr('Lỗi tải lịch sử kiểm kê: $e'),
                        style: const TextStyle(color: AppColors.danger),
                      ),
                    ),
                    data: (audits) {
                      if (audits.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceSubtle,
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.md,
                                  ),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.inventory_2_outlined,
                                          color: AppColors.primary,
                                          size: 18,
                                        ),
                                        SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            appTr(
                                              'Hồ sơ khởi tạo tài sản ban đầu',
                                            ),
                                            style: TextStyle(
                                              fontFamily: AppTypography.sans,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.ink,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const Divider(
                                      height: 16,
                                      color: AppColors.border,
                                    ),
                                    _buildAssetAuditHistoryRow(
                                      appTr('Số lượng bàn giao ban đầu:'),
                                      '${asset.quantity} ${asset.unit}',
                                    ),
                                    _buildAssetAuditHistoryRow(
                                      appTr('Tình trạng tiếp nhận:'),
                                      appTr('Nguyên vẹn (Good)'),
                                    ),
                                    _buildAssetAuditHistoryRow(
                                      appTr('Vị trí lưu kho:'),
                                      asset.storageLocation,
                                    ),
                                    _buildAssetAuditHistoryRow(
                                      appTr('Ngày tiếp nhận vào kho:'),
                                      DateFormat('dd/MM/yyyy HH:mm')
                                          .format(asset.createdAt),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                appTr(
                                  'Tài sản chưa có đợt kiểm kê hiện trạng định kỳ nào phát sinh.',
                                ),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: AppTypography.sans,
                                  fontSize: 12,
                                  color: AppColors.inkSecondary,
                                ),
                              ),
                              const SizedBox(height: 14),
                              if (canAudit)
                                ElevatedButton.icon(
                                  onPressed: () {
                                    Navigator.of(ctx).pop();
                                    _showAssetAuditModal(asset);
                                  },
                                  icon: const Icon(
                                    Icons.edit_calendar,
                                    size: 16,
                                  ),
                                  label: Text(
                                    appTr('Tiến Hành Kiểm Kê Hiện Trạng Ngay'),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.emerald,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.sm,
                                      ),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 10,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        );
                      }
                      return ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: audits.length,
                        separatorBuilder: (_, _) =>
                            const Divider(height: 1, color: AppColors.border),
                        itemBuilder: (_, i) {
                          final a = audits[i];
                          final dateStr = a.auditDate != null
                              ? DateFormat('dd/MM/yyyy HH:mm')
                                    .format(a.auditDate!)
                              : appTr('Gần đây');
                          return ListTile(
                            dense: true,
                            leading: const CircleAvatar(
                              backgroundColor: AppColors.emeraldSoft,
                              child: Icon(
                                Icons.verified,
                                color: AppColors.emerald,
                                size: 18,
                              ),
                            ),
                            title: Text(
                              appTr(
                                'SL thực tế: ${a.actualQuantity} • Tình trạng: ${a.conditionStatus}',
                              ),
                              style: const TextStyle(
                                fontFamily: AppTypography.sans,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              appTr(
                                'Ngày: $dateStr\nVị trí: ${a.storageLocation ?? 'Chưa rõ'}${a.notes != null ? ' • Ghi chú: ${a.notes}' : ''}',
                              ),
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(appTr('Đóng')),
          ),
        ],
      ),
    );
  }

  // Hộp thoại kiểm tra chốt tình trạng hiện vật trước khi đóng sự kiện (US-51, Task #181)
  void _showClosureCheckModal(BuildContext context) {
    ref.read(eventListProvider.notifier).loadEvents();
    String? selectedEventId;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(appTr('Kiểm tra chốt hiện vật sau sự kiện')),
          content: Consumer(
            builder: (context, ref, _) {
              final events = ref.watch(eventListProvider);
              if (events.isLoading) return const LinearProgressIndicator();
              if (events.errorMessage != null) {
                return TextButton(
                  onPressed: () =>
                      ref.read(eventListProvider.notifier).loadEvents(),
                  child: Text(appTr('Không thể tải sự kiện. Thử lại')),
                );
              }
              if (events.events.isEmpty) return Text(appTr('Chưa có sự kiện.'));
              final eventId = selectedEventId ?? events.events.first.eventId;
              final pending = ref.watch(
                eventPendingInKindCheckProvider(eventId),
              );
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
                    borderRadius: AppTheme.dropdownBorderRadius,
                    dropdownColor: AppColors.surface,
                    style: AppTheme.dropdownTextStyle,
                    icon: AppTheme.dropdownIcon,
                    initialValue: eventId,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: appTr('Sự kiện')),
                    items: [
                      for (final event in events.events)
                        DropdownMenuItem(
                          value: event.eventId,
                          child: Text(event.eventName),
                        ),
                    ],
                    onChanged: (value) =>
                        setDialogState(() => selectedEventId = value),
                  ),
                  const SizedBox(height: 16),
                  pending.when(
                    loading: () => const LinearProgressIndicator(),
                    error: (_, _) => TextButton(
                      onPressed: () => ref.invalidate(
                        eventPendingInKindCheckProvider(eventId),
                      ),
                      child: Text(
                        appTr('Không thể tải tình trạng hiện vật. Thử lại'),
                      ),
                    ),
                    data: (check) => Text(
                      check.hasPendingItems
                          ? appTr(
                              'Còn ${check.pendingCount} hiện vật chưa chốt hướng xử lý.',
                            )
                          : appTr('Không còn hiện vật chờ xử lý.'),
                    ),
                  ),
                ],
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(appTr('Đóng')),
            ),
          ],
        ),
      ),
    );
  }
}
