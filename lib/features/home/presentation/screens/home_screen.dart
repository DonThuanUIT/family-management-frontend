import 'dart:async';
import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/security/rbac_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/heritage_shell_scope.dart';
import '../widgets/genealogy_tree_nodes.dart';
import '../widgets/genealogy_tree_skeleton.dart';
import '../../../auth/presentation/providers/auth_state_provider.dart';
import '../../../shared/presentation/widgets/heritage_nav_bar.dart';
import '../../../genealogy/presentation/providers/genealogy_providers.dart';
import '../../../genealogy/presentation/widgets/branch_detail_sidebar.dart';
import '../../../genealogy/presentation/widgets/transfer_node_dialog.dart';
import '../../../genealogy/data/models/branch_models.dart';
import '../../../genealogy/data/repositories/genealogy_repository_impl.dart';
import '../../../contribution/presentation/providers/branch_recursive_contribution_providers.dart';
import '../../../event/presentation/providers/event_providers.dart';
import '../../../../core/theme/app_theme.dart';

import '../../../../core/l10n/app_translator.dart';

/// Nền lưới chấm giấy dó ấm cho canvas Cây Phả Hệ.
class _DotGridPainter extends CustomPainter {
  const _DotGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.primary.withAlpha(14)
      ..style = PaintingStyle.fill;
    const step = 22.0;
    for (double x = step / 2; x < size.width; x += step) {
      for (double y = step / 2; y < size.height; y += step) {
        canvas.drawCircle(Offset(x, y), 1.1, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotGridPainter oldDelegate) => false;
}

/// Màn hình Cây Phả Hệ Trực Quan Đa Chi Phái (Stitch Warm Editorial Heritage)
/// Hỗ trợ Pan & Zoom, Đóng/Mở nhánh con, Popover tóm tắt (US-29, Task #110)
/// Thanh tìm kiếm thông minh kèm bộ lọc thế hệ, auto-pan/focus & highlight (US-30, Task #112)
/// Điều chuyển nhánh/thành viên kèm cảnh báo lỗi đệ quy (US-28, Task #108)
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  static const _rootCardWidth = kRootNodeWidth;
  static const _minScale = 0.25;
  static const _maxScale = 2.5;

  // Bộ điều khiển Pan & Zoom (InteractiveViewer) (US-29, Task #110)
  final TransformationController _transformationController =
      TransformationController();
  Size _canvasSize = Size.zero;
  double _treeWidth = 0;

  // Danh sách các chi nhánh đang bị thu gọn (Collapse/Expand theo từng nhánh) (US-29, Task #110)
  final Set<String> _collapsedBranchIds = {};

  // Trạng thái hiển thị mở rộng toàn bộ các đời phả hệ
  bool _isFullTreeExpanded = true;

  // ID của chi/nhánh đang được chọn
  String? _selectedBranchId;

  // Thành viên cụ thể đang được chọn (nếu click vào thẻ thành viên)
  BranchMemberItem? _selectedMember;

  // Trạng thái hiển thị Sidebar chi tiết (trên màn hình rộng)
  bool _isSidebarOpen = false;
  String? _lastAuthSessionKey;

  List<String> _collectBranchIds(BranchTreeNodeDto node) {
    final ids = <String>[node.branchId];
    for (final child in node.children) {
      ids.addAll(_collectBranchIds(child));
    }
    return ids;
  }

  // ID thành viên & chi nhánh đang được highlight do tìm kiếm (US-30, Task #112)
  String? _highlightedMemberId;
  String? _highlightedBranchId;

  // Bộ điều khiển tìm kiếm thông minh (US-30, Task #112)
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;
  int _searchRevision = 0;
  List<MemberSearchDto> _searchResults = [];
  bool _isSearching = false;
  bool _showSearchOverlay = false;
  int? _selectedGenerationFilter;
  String? _selectedBranchFilter;

  @override
  void dispose() {
    _transformationController.dispose();
    _searchController.dispose();
    _searchDebounce?.cancel();
    super.dispose();
  }

  // Thu phóng Pan & Zoom
  void _zoom(double factor) {
    final current = _transformationController.value;
    final currentScale = current.getMaxScaleOnAxis();
    final nextScale = (currentScale * factor).clamp(_minScale, _maxScale);
    final anchor = _canvasSize.center(Offset.zero);
    final sceneAnchor = _transformationController.toScene(anchor);
    _transformationController.value = Matrix4.identity()
      ..translateByDouble(
        anchor.dx - sceneAnchor.dx * nextScale,
        anchor.dy - sceneAnchor.dy * nextScale,
        0,
        1,
      )
      ..scaleByDouble(nextScale, nextScale, nextScale, 1);
  }

  void _resetZoom() {
    if (_canvasSize.isEmpty) return;
    final scale = ((_canvasSize.width - 32) / _rootCardWidth).clamp(
      _minScale,
      1.0,
    );
    _transformationController.value = Matrix4.identity()
      ..translateByDouble((_canvasSize.width - _treeWidth * scale) / 2, 0, 0, 1)
      ..scaleByDouble(scale, scale, scale, 1);
  }

  void _layoutCanvas(Size size, double treeWidth) {
    if (_canvasSize.width == size.width && _treeWidth == treeWidth) {
      _canvasSize = size;
      return;
    }
    _canvasSize = size;
    _treeWidth = treeWidth;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _resetZoom();
    });
  }

  // Đóng/mở từng nhánh con (US-29, Task #110)
  void _toggleBranchCollapse(String branchId) {
    setState(() {
      if (_collapsedBranchIds.contains(branchId)) {
        _collapsedBranchIds.remove(branchId);
      } else {
        _collapsedBranchIds.add(branchId);
      }
    });
  }

  // Tìm kiếm thông minh nối API thực tế `GET /api/v1/members/search` (US-30, Task #112)
  void _onSearchChanged(String query) {
    _searchDebounce?.cancel();
    final revision = ++_searchRevision;
    if (query.trim().isEmpty &&
        _selectedGenerationFilter == null &&
        _selectedBranchFilter == null) {
      setState(() {
        _searchResults = [];
        _isSearching = false;
        _showSearchOverlay = false;
      });
      return;
    }

    _searchDebounce = Timer(const Duration(milliseconds: 300), () async {
      setState(() => _isSearching = true);
      try {
        final repo = ref.read(genealogyRepositoryProvider);
        final results = await repo.searchMembers(
          keyword: query.trim().isNotEmpty ? query.trim() : null,
          generation: _selectedGenerationFilter,
          branchId: _selectedBranchFilter,
        );
        if (mounted && revision == _searchRevision) {
          setState(() {
            _searchResults = results;
            _isSearching = false;
            _showSearchOverlay = results.isNotEmpty;
          });
        }
      } catch (e) {
        if (mounted && revision == _searchRevision) {
          setState(() {
            _isSearching = false;
            _searchResults = [];
          });
        }
      }
    });
  }

  // Khi chọn một kết quả tìm kiếm: auto-expand, auto-focus & highlight (US-30, Task #112)
  void _selectSearchResult(
    MemberSearchDto member,
    BranchTreeNodeDto tree,
    bool isWide,
  ) {
    setState(() {
      _showSearchOverlay = false;
      _highlightedMemberId = member.memberId;
      _highlightedBranchId = member.branchId;

      // Mở rộng tất cả các nhánh để hiện thành viên này
      if (member.branchId != null) {
        _collapsedBranchIds.remove(member.branchId!);
        _collapsedBranchIds.remove('${member.branchId!}__DAI_TON');
      }
      _collapsedBranchIds.remove(tree.branchId);
      _collapsedBranchIds.remove('${tree.branchId}__DAI_TON');
      _collapsedBranchIds.remove('ROOT_SUBMEMBERS');
      _isFullTreeExpanded = true;

      // Tự động cuộn & focus lại trung tâm khung nhìn
      _resetZoom();

      // Cập nhật selected member
      _selectedMember = BranchMemberItem(
        memberId: member.memberId,
        fullName: member.fullName,
        generation: member.generation,
        birthDeathInfo: member.dateOfBirth != null
            ? 'Sinh ${member.dateOfBirth!.split('-').first}'
            : null,
        roleInBranch: appTr('Đời ${member.generation}'),
        isActivated: !member.isPlaceholder,
      );
      if (member.branchId != null) {
        _selectedBranchId = member.branchId;
      }
      _isSidebarOpen = true;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          appTr(
            'Đã định vị & làm nổi bật: ${member.fullName} (Đời ${member.generation})',
          ),
        ),
        backgroundColor: const Color(0xFF006E2A),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // Mở hộp thoại Popover xem tóm tắt khi click nút (US-29, Task #110)
  void _showNodePopover(
    BuildContext context,
    BranchUiDetail detail,
    BranchTreeNodeDto rootTree,
  ) {
    final canManageThisBranch = ref
        .read(dualRbacSessionProvider)
        .canManageBranch(
          branchId: detail.id,
          representativeId: detail.representativeId,
          representativeName: detail.representative,
        );
    final session = ref.read(dualRbacSessionProvider);
    final canEditTree =
        session.isAdmin ||
        session.isClanHead ||
        (session.isBranchHead &&
            _isBranchInSubtree(rootTree, session.managedBranchId, detail.id));
    final canTransferThisBranch =
        canManageThisBranch ||
        (session.isBranchHead &&
            _isBranchInSubtree(rootTree, session.managedBranchId, detail.id));
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFFFFDFB),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFDAC1BA)),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF8F482F).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.account_tree,
                color: Color(0xFF8F482F),
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    detail.name,
                    style: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1C1C1A),
                    ),
                  ),
                  Text(
                    detail.badge,
                    style: const TextStyle(
                      fontFamily: AppTypography.monoFamily,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF8F482F),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _popoverRow(
              Icons.person,
              appTr('Người đại diện'),
              detail.representative,
            ),
            const SizedBox(height: 8),
            _popoverRow(
              Icons.groups,
              appTr('Tổng thành viên'),
              appTr(
                '${detail.memberCount} thành viên (${detail.activatedMemberCount} đã kích hoạt)',
              ),
            ),
            const SizedBox(height: 8),
            _popoverRow(Icons.qr_code, appTr('Mã chi phái'), detail.code),
            const SizedBox(height: 8),
            _popoverRow(Icons.info_outline, appTr('Mô tả'), detail.description),
          ],
        ),
        actions: [
          if (canEditTree && !detail.isRoot)
            TextButton.icon(
              onPressed:
                  detail.memberCount == 0 &&
                      _hasNoChildren(rootTree, detail.id) &&
                      (detail.representativeId == null ||
                          detail.representativeId!.isEmpty)
                  ? () async {
                      Navigator.of(ctx).pop();
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (d) => AlertDialog(
                          title: Text(appTr('Xóa nhánh')),
                          content: Text(
                            appTr(
                              'Xóa nhánh “${detail.name}”? Thao tác này không thể hoàn tác.',
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(d, false),
                              child: Text(appTr('Hủy')),
                            ),
                            FilledButton(
                              onPressed: () => Navigator.pop(d, true),
                              child: Text(appTr('Xóa')),
                            ),
                          ],
                        ),
                      );
                      if (ok == true) {
                        try {
                          await ref
                              .read(genealogyRepositoryProvider)
                              .deleteBranch(detail.id);
                          ref.invalidate(branchTreeProvider);
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(appTr('Không thể xóa nhánh: $e')),
                              ),
                            );
                          }
                        }
                      }
                    }
                  : null,
              icon: const Icon(Icons.delete_outline),
              label: Text(
                detail.representativeId != null &&
                        detail.representativeId!.isNotEmpty
                    ? appTr('Nhánh còn Trưởng chi')
                    : (detail.memberCount == 0 &&
                              _hasNoChildren(rootTree, detail.id)
                          ? appTr('Xóa nhánh')
                          : appTr('Nhánh còn dữ liệu')),
              ),
            ),
          if (canEditTree)
            TextButton.icon(
              onPressed: () {
                Navigator.of(ctx).pop();
                _handleCreateChildBranch(context, detail);
              },
              icon: const Icon(Icons.add),
              label: Text(appTr('Tạo nhánh con')),
            ),
          if (canTransferThisBranch)
            OutlinedButton.icon(
              onPressed: () {
                Navigator.of(ctx).pop();
                _showTransferDialog(rootTree, initialBranchId: detail.id);
              },
              icon: const Icon(Icons.swap_horiz, size: 16),
              label: Text(appTr('Điều Chuyển Nhánh')),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF8F482F),
                side: const BorderSide(color: Color(0xFF8F482F)),
              ),
            ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              setState(() {
                _selectedBranchId = detail.id;
                _selectedMember = null;
                _isSidebarOpen = true;
              });
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8F482F),
              foregroundColor: Colors.white,
            ),
            child: Text(appTr('Xem Danh Sách')),
          ),
        ],
      ),
    );
  }

  bool _hasNoChildren(BranchTreeNodeDto root, String branchId) {
    BranchTreeNodeDto? find(BranchTreeNodeDto node) {
      if (node.branchId == branchId) return node;
      for (final child in node.children) {
        final match = find(child);
        if (match != null) return match;
      }
      return null;
    }

    return find(root)?.children.isEmpty ?? false;
  }

  bool _isBranchInSubtree(
    BranchTreeNodeDto root,
    String? managedBranchId,
    String targetBranchId,
  ) {
    if (managedBranchId == null || managedBranchId.isEmpty) return false;
    BranchTreeNodeDto? find(BranchTreeNodeDto node) {
      if (node.branchId == managedBranchId) return node;
      for (final child in node.children) {
        final match = find(child);
        if (match != null) return match;
      }
      return null;
    }

    bool contains(BranchTreeNodeDto node) =>
        node.branchId == targetBranchId || node.children.any(contains);
    final managedRoot = find(root);
    return managedRoot != null && contains(managedRoot);
  }

  Future<void> _handleCreateChildBranch(
    BuildContext context,
    BranchUiDetail detail,
  ) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _CreateChildBranchDialog(),
    );
    if (name == null || name.trim().isEmpty) {
      return;
    }
    try {
      await ref
          .read(genealogyRepositoryProvider)
          .createChildBranch(
            CreateChildBranchRequestDto(
              parentBranchId: detail.id,
              branchName: name.trim(),
            ),
          );
      ref.invalidate(branchTreeProvider);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(appTr('Không thể tạo nhánh con: $e'))),
        );
      }
    }
  }

  Widget _popoverRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: const Color(0xFF8F482F)),
        const SizedBox(width: 8),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: const TextStyle(
                fontFamily: AppTypography.sans,
                fontSize: 13,
                color: Color(0xFF1C1C1A),
              ),
              children: [
                TextSpan(
                  text: '$label: ',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                TextSpan(text: value),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // Mở hộp thoại điều chuyển (US-28, Task #108)
  void _showTransferDialog(
    BranchTreeNodeDto rootTree, {
    String? initialBranchId,
    BranchMemberItem? initialMember,
  }) {
    if (!ref.read(dualRbacSessionProvider).canTransferGenealogyNodes) return;
    showDialog(
      context: context,
      builder: (_) => TransferNodeDialog(
        rootTree: rootTree,
        initialBranchId: initialBranchId,
        initialMember: initialMember,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final treeAsync = ref.watch(branchTreeProvider);
    final rootBranchState = ref.watch(rootBranchProvider);
    final authState = ref.watch(authStateProvider);
    final session = ref.watch(dualRbacSessionProvider);
    final sessionKey =
        '${authState.user?.accountId ?? ''}:${authState.user?.clanId ?? ''}';
    if (_lastAuthSessionKey != null && _lastAuthSessionKey != sessionKey) {
      _selectedBranchId = null;
      _selectedMember = null;
      _isSidebarOpen = false;
      _highlightedBranchId = null;
      _highlightedMemberId = null;
      _collapsedBranchIds.clear();
    }
    _lastAuthSessionKey = sessionKey;

    final currentMemberId = authState.user?.memberId ?? session.memberId;
    final isClanHead =
        authState.user?.roles.contains('ROLE_CLAN_HEAD') == true ||
        session.globalRoles.contains(SystemRole.roleClanHead);

    const kPrimaryColor = AppColors.primary;
    const kBgColor = AppColors.canvas;

    final isWide = MediaQuery.of(context).size.width >= 900;
    final isAuthOrTreeLoading = authState.isLoading || treeAsync.isLoading;

    return Scaffold(
      backgroundColor: HeritageShellScope.scaffoldBackgroundColor(
        context,
        kBgColor,
      ),
      appBar: HeritageShellScope.appBarOrNull(
        context,
        const HeritageNavBar(currentRoute: '/home'),
      ),
      bottomNavigationBar: const HeritageBottomNavBar(currentRoute: '/home'),
      body: isAuthOrTreeLoading
          ? GenealogyTreeSkeleton(isWide: isWide)
          : treeAsync.when(
              loading: () => GenealogyTreeSkeleton(isWide: isWide),
              error: (err, stack) => Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 60,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        size: 48,
                        color: Color(0xFFBA1A1A),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        appTr('Lỗi tải cây phả hệ: $err'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 14,
                          color: Color(0xFFBA1A1A),
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () => ref.refresh(branchTreeProvider),
                        icon: const Icon(Icons.refresh, size: 18),
                        label: Text(appTr('Thử lại')),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kPrimaryColor,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              data: (tree) {
                final allBranchIds = _collectBranchIds(tree);
                final branchMemberStates = [
                  for (final id in allBranchIds)
                    ref.watch(branchMembersProvider(id)),
                ];
                if (branchMemberStates.any((state) => state.isLoading)) {
                  return GenealogyTreeSkeleton(isWide: isWide);
                }

                // Khởi tạo nhánh chọn mặc định là Nhánh Gốc nếu chưa chọn
                final activeBranchId = _selectedBranchId ?? tree.branchId;
                final activeBranchMembersAsync = ref.watch(
                  branchMembersProvider(activeBranchId),
                );
                final activeBranchMembers =
                    activeBranchMembersAsync.value ?? [];

                final rootMembersAsync = ref.watch(
                  branchMembersProvider(tree.branchId),
                );
                final rootMembers = rootMembersAsync.value ?? [];

                // Tự động phân giải tên Khởi Tổ thông minh nếu backend chưa set representativeName
                final effectiveRootRepresentative =
                    (tree.representativeName != null &&
                        tree.representativeName!.trim().isNotEmpty)
                    ? tree.representativeName!
                    : (rootMembers
                              .firstWhereOrNull((m) => m.generation == 1)
                              ?.fullName ??
                          (rootMembers.isNotEmpty
                              ? rootMembers.first.fullName
                              : appTr('Chưa cập nhật')));

                // Xác định nhánh được chọn để hiển thị ở Sidebar
                final BranchUiDetail selectedDetail;
                if (_selectedMember != null) {
                  selectedDetail = BranchUiDetail(
                    id: activeBranchId,
                    name: appTr('Hồ Sơ: ${_selectedMember!.fullName}'),
                    badge: appTr('ĐỜI ${_selectedMember!.generation}'),
                    code: _selectedMember!.memberId,
                    representative: _selectedMember!.fullName,
                    representativeId: _findDemographicsBranch(
                      tree,
                      activeBranchId,
                    )?.representativeId,
                    representativeSubtext:
                        _selectedMember!.birthDeathInfo ??
                        appTr('Thành viên Đời ${_selectedMember!.generation}'),
                    memberCount: 1,
                    activatedMemberCount: _selectedMember!.isActivated ? 1 : 0,
                    fundAmount: '0 đ',
                    description: appTr(
                      'Hồ sơ thành viên chính thức thuộc phả hệ dòng họ ${tree.clanName}.',
                    ),
                    members: [_selectedMember!],
                    isRoot: false,
                  );
                } else if (activeBranchId == tree.branchId) {
                  final isRootCurrentUser =
                      currentMemberId.isNotEmpty &&
                      currentMemberId == tree.representativeId;
                  selectedDetail = BranchUiDetail(
                    id: tree.branchId,
                    name: tree.branchName,
                    badge: isRootCurrentUser
                        ? appTr('★ VỊ TRÍ CỦA BẠN • TRƯỞNG TỘC')
                        : appTr('CỤ TỔ • ĐỜI 1'),
                    code: tree.branchId,
                    representative: effectiveRootRepresentative,
                    representativeSubtext: appTr(
                      'Trưởng Tộc • Đại diện Dòng họ',
                    ),
                    representativeId: tree.representativeId,
                    memberCount: tree.memberCount,
                    activatedMemberCount:
                        rootMembers.where((m) => m.isActivated).isNotEmpty
                        ? rootMembers.where((m) => m.isActivated).length
                        : tree.memberCount,
                    fundAmount: '0 đ',
                    description:
                        rootBranchState.branch?.description ??
                        appTr(
                          'Chi nhánh gốc lập gia phả dòng họ, nơi quy tụ toàn thể con cháu.',
                        ),
                    successionChain: [effectiveRootRepresentative],
                    members: rootMembers,
                    isRoot: true,
                    generationLevel: tree.generationLevel,
                  );
                } else {
                  // Nhánh phụ được chọn
                  BranchTreeNodeDto? foundChild;
                  void searchNode(BranchTreeNodeDto n) {
                    if (n.branchId == activeBranchId) {
                      foundChild = n;
                      return;
                    }
                    for (final c in n.children) {
                      searchNode(c);
                    }
                  }

                  searchNode(tree);

                  final childNode =
                      foundChild ??
                      (tree.children.isNotEmpty ? tree.children.first : tree);
                  final childMembersAsync = ref.watch(
                    branchMembersProvider(childNode.branchId),
                  );
                  final childMembers = childMembersAsync.value ?? [];
                  final effectiveChildRep =
                      (childNode.representativeName != null &&
                          childNode.representativeName!.trim().isNotEmpty)
                      ? childNode.representativeName!
                      : (childMembers
                                .firstWhereOrNull(
                                  (m) =>
                                      m.roleInBranch.contains(
                                        appTr('Trưởng'),
                                      ) ||
                                      m.generation == childNode.generationLevel,
                                )
                                ?.fullName ??
                            (childMembers.isNotEmpty
                                ? childMembers.first.fullName
                                : appTr('Chưa cập nhật')));

                  final isChildCurrentUser =
                      currentMemberId.isNotEmpty &&
                      currentMemberId == childNode.representativeId;

                  selectedDetail = BranchUiDetail(
                    id: childNode.branchId,
                    name: childNode.branchName,
                    badge: isChildCurrentUser
                        ? appTr('★ VỊ TRÍ CỦA BẠN • TRƯỞNG CHI')
                        : appTr(
                            'Chi ${childNode.branchName} • Đời ${childNode.generationLevel}',
                          ),
                    code: childNode.branchId,
                    representative: effectiveChildRep,
                    representativeSubtext: appTr(
                      'Đại diện Chi • Đời ${childNode.generationLevel}',
                    ),
                    representativeId: childNode.representativeId,
                    memberCount: childNode.memberCount,
                    activatedMemberCount:
                        activeBranchMembers
                            .where((m) => m.isActivated)
                            .isNotEmpty
                        ? activeBranchMembers.where((m) => m.isActivated).length
                        : childNode.memberCount,
                    fundAmount: '0 đ',
                    description: appTr(
                      'Chi nhánh trực thuộc phả hệ dòng họ ${tree.clanName}.',
                    ),
                    successionChain: [
                      effectiveRootRepresentative,
                      effectiveChildRep,
                    ],
                    members: activeBranchMembers,
                    isRoot: false,
                    generationLevel: childNode.generationLevel,
                  );
                }

                final isRootCurrentUser =
                    currentMemberId.isNotEmpty &&
                    currentMemberId == tree.representativeId;

                final rootUiDetail = BranchUiDetail(
                  id: tree.branchId,
                  name: tree.branchName,
                  badge: isRootCurrentUser
                      ? appTr('★ VỊ TRÍ CỦA BẠN • TRƯỞNG TỘC')
                      : appTr('CỤ TỔ • ĐỜI 1'),
                  code: tree.branchId,
                  representative: effectiveRootRepresentative,
                  representativeSubtext: appTr('Trưởng Tộc • Đại diện Dòng họ'),
                  representativeId: tree.representativeId,
                  memberCount: tree.memberCount,
                  activatedMemberCount:
                      rootMembers.where((m) => m.isActivated).isNotEmpty
                      ? rootMembers.where((m) => m.isActivated).length
                      : tree.memberCount,
                  fundAmount: '0 đ',
                  description:
                      rootBranchState.branch?.description ??
                      appTr(
                        'Chi nhánh gốc lập gia phả dòng họ, nơi quy tụ toàn thể con cháu.',
                      ),
                  members: rootMembers,
                  isRoot: true,
                );

                final displayTreeRoot = _buildDisplayTree(
                  tree: tree,
                  rootUiDetail: rootUiDetail,
                  rootMembers: rootMembers,
                  isRootCurrentUser: isRootCurrentUser,
                  currentMemberId: currentMemberId,
                  session: session,
                );

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // VÙNG CANVAS HIỂN THỊ CÂY PHẢ HỆ
                    Expanded(
                      child: Stack(
                        children: [
                          Column(
                            children: [
                              if (isWide)
                                _buildTreeToolbar(tree, isWide)
                              else
                                ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxHeight:
                                        MediaQuery.of(context).size.height *
                                        0.45,
                                  ),
                                  child: SingleChildScrollView(
                                    child: _buildTreeToolbar(tree, isWide),
                                  ),
                                ),

                              // CANVAS INTERACTIVE VIEWER HỖ TRỢ PAN & ZOOM (US-29, Task #110)
                              Expanded(
                                child: CustomPaint(
                                  painter: const _DotGridPainter(),
                                  child: LayoutBuilder(
                                    builder: (context, constraints) {
                                      final totalTreeWidth =
                                          measureGenealogySubtreeWidth(
                                            displayTreeRoot,
                                            collapsedIds: _collapsedBranchIds,
                                            isFullTreeExpanded:
                                                _isFullTreeExpanded,
                                          );
                                      _layoutCanvas(
                                        constraints.biggest,
                                        totalTreeWidth,
                                      );
                                      return InteractiveViewer(
                                        transformationController:
                                            _transformationController,
                                        boundaryMargin: const EdgeInsets.all(
                                          1200,
                                        ),
                                        minScale: _minScale,
                                        maxScale: _maxScale,
                                        constrained: false,
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 24,
                                          ),
                                          child: GenealogyRecursiveSubtree(
                                            node: displayTreeRoot,
                                            collapsedIds: _collapsedBranchIds,
                                            isFullTreeExpanded:
                                                _isFullTreeExpanded,
                                            selectedBranchId: activeBranchId,
                                            selectedMemberId:
                                                _selectedMember?.memberId,
                                            highlightedBranchId:
                                                _highlightedBranchId,
                                            highlightedMemberId:
                                                _highlightedMemberId,
                                            onSelectNode: (node) {
                                              final targetDetail =
                                                  node.branchDetail ??
                                                  rootUiDetail;
                                              if (node.kind ==
                                                      GenealogyDisplayNodeKind
                                                          .memberLeaf &&
                                                  node.member != null) {
                                                _openMemberDetails(
                                                  node.branchId,
                                                  targetDetail,
                                                  node.member!,
                                                );
                                                return;
                                              }
                                              _handleSelectBranch(
                                                node.branchId,
                                                targetDetail,
                                                isWide,
                                              );
                                            },
                                            onToggleCollapse: (node) {
                                              if (node.kind ==
                                                      GenealogyDisplayNodeKind
                                                          .rootAncestor &&
                                                  !_isFullTreeExpanded) {
                                                setState(() {
                                                  _isFullTreeExpanded = true;
                                                  _collapsedBranchIds.remove(
                                                    node.id,
                                                  );
                                                });
                                                return;
                                              }
                                              _toggleBranchCollapse(node.id);
                                            },
                                            onShowPopover: (node) {
                                              _showNodePopover(
                                                context,
                                                node.branchDetail ??
                                                    rootUiDetail,
                                                tree,
                                              );
                                            },
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),

                          // THANH ĐIỀU KHIỂN PAN & ZOOM (US-29, Task #110)
                          Positioned(
                            bottom: 20,
                            right: 20,
                            child: Container(
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(color: AppColors.border),
                                boxShadow: AppShadows.elevatedShadow,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    onPressed: () => _zoom(1.25),
                                    tooltip: appTr('Phóng to (+)'),
                                    icon: const Icon(
                                      Icons.add,
                                      size: 20,
                                      color: kPrimaryColor,
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () => _zoom(0.8),
                                    tooltip: appTr('Thu nhỏ (-)'),
                                    icon: const Icon(
                                      Icons.remove,
                                      size: 20,
                                      color: kPrimaryColor,
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: _resetZoom,
                                    tooltip: appTr('Căn giữa cây phả hệ'),
                                    icon: const Icon(
                                      Icons.center_focus_strong,
                                      size: 20,
                                      color: kPrimaryColor,
                                    ),
                                  ),
                                  if (isWide)
                                    IconButton(
                                      onPressed: () => setState(
                                        () => _isSidebarOpen = !_isSidebarOpen,
                                      ),
                                      tooltip: _isSidebarOpen
                                          ? appTr('Thu gọn bảng chi tiết')
                                          : appTr('Mở bảng chi tiết'),
                                      icon: Icon(
                                        _isSidebarOpen
                                            ? Icons.view_sidebar
                                            : Icons.view_sidebar_outlined,
                                        size: 20,
                                        color: kPrimaryColor,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // BẢNG SIDEBAR BÊN PHẢI (HIỂN THỊ TRÊN MÀN HÌNH RỘNG >= 900px)
                    if (isWide && _isSidebarOpen)
                      BranchDetailSidebar(
                        onMemberUpdated: _refreshAfterDemographics,
                        onCreateChildBranch: () =>
                            _handleCreateChildBranch(context, selectedDetail),
                        branch: selectedDetail,
                        onClose: () => setState(() {
                          _isSidebarOpen = false;
                          _selectedMember = null;
                        }),
                        onEdit: (selectedDetail.isRoot && isClanHead)
                            ? () => context.push('/branches/root/edit')
                            : (!selectedDetail.isRoot &&
                                  session.canManageBranch(
                                    branchId: selectedDetail.id,
                                  ))
                            ? () => _showTransferDialog(
                                tree,
                                initialBranchId: selectedDetail.id,
                              )
                            : null,
                      ),
                  ],
                );
              },
            ),
    );
  }

  Widget _buildTreeToolbar(BranchTreeNodeDto tree, bool isWide) {
    const accent = AppColors.primary;
    const border = AppColors.border;
    final session = ref.watch(dualRbacSessionProvider);
    final contribution = ref.watch(treeContributionFilterProvider);
    final contributionActions = ref.read(
      treeContributionFilterProvider.notifier,
    );
    final events = contribution.isContributionViewEnabled
        ? ref.watch(eventListProvider).events
        : null;
    final selectedEvent = events?.firstWhereOrNull(
      (event) => event.eventId == contribution.selectedEventId,
    );
    final buttonPadding = EdgeInsets.symmetric(
      horizontal: isWide ? 14 : 10,
      vertical: 4,
    );
    final buttonMinSize = Size(0, isWide ? 42 : 36);
    final buttonTextStyle = TextStyle(
      fontFamily: AppTypography.sans,
      height: 1.25,
      fontSize: isWide ? 13 : 12,
    );
    final outline = OutlinedButton.styleFrom(
      foregroundColor: accent,
      backgroundColor: AppColors.surface,
      side: const BorderSide(color: AppColors.borderStrong),
      padding: buttonPadding,
      minimumSize: buttonMinSize,
      textStyle: buttonTextStyle,
    );
    final contributionToggleStyle = contribution.isContributionViewEnabled
        ? OutlinedButton.styleFrom(
            foregroundColor: AppColors.goldText,
            backgroundColor: AppColors.goldSoft,
            side: const BorderSide(color: AppColors.gold, width: 1.3),
            padding: buttonPadding,
            minimumSize: buttonMinSize,
            textStyle: buttonTextStyle,
          )
        : outline;
    InputDecoration fieldDecoration(String hint, IconData icon) =>
        InputDecoration(
          hintText: hint,
          prefixIcon: Icon(icon, size: 19),
          prefixIconColor: accent,
          isDense: true,
          filled: true,
          fillColor: AppColors.surfaceSubtle,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 11,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: border),
          ),
        );

    final search = TextField(
      controller: _searchController,
      onChanged: _onSearchChanged,
      textInputAction: TextInputAction.search,
      decoration:
          fieldDecoration(
            appTr('Tìm theo tên hoặc mã thành viên'),
            Icons.search,
          ).copyWith(
            suffixIcon: _isSearching
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : _searchController.text.isNotEmpty
                ? IconButton(
                    tooltip: appTr('Xóa tìm kiếm'),
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () {
                      _searchController.clear();
                      _onSearchChanged('');
                    },
                  )
                : null,
          ),
    );
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: border)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OverflowBar(
                  alignment: MainAxisAlignment.spaceBetween,
                  overflowSpacing: 8,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.account_tree_outlined, color: accent),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            tree.clanName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: AppTypography.serif,
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        OutlinedButton.icon(
                          style: outline,
                          onPressed: () => setState(
                            () => _isFullTreeExpanded = !_isFullTreeExpanded,
                          ),
                          icon: Icon(
                            _isFullTreeExpanded
                                ? Icons.unfold_less
                                : Icons.unfold_more,
                            size: 18,
                          ),
                          label: Text(
                            _isFullTreeExpanded
                                ? appTr('Thu Gọn Sơ Đồ')
                                : appTr('Hiện Đầy Đủ Cây (Tất Cả Đời)'),
                          ),
                        ),
                        OutlinedButton.icon(
                          style: contributionToggleStyle,
                          onPressed: contributionActions.toggleContributionView,
                          icon: Icon(
                            contribution.isContributionViewEnabled
                                ? Icons.visibility_off_outlined
                                : Icons.stars_outlined,
                            size: 18,
                          ),
                          label: Text(
                            contribution.isContributionViewEnabled
                                ? appTr('Ẩn đóng góp')
                                : appTr('Xem tổng đóng góp theo chi'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                LayoutBuilder(
                  builder: (context, constraints) {
                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SizedBox(
                          width: constraints.maxWidth >= 580
                              ? 320
                              : constraints.maxWidth,
                          child: search,
                        ),
                        SizedBox(
                          width: 172,
                          child: DropdownButtonFormField<int?>(
                            menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
                            borderRadius: AppTheme.dropdownBorderRadius,
                            dropdownColor: AppColors.surface,
                            style: AppTheme.dropdownTextStyle,
                            icon: AppTheme.dropdownIcon,
                            initialValue: _selectedGenerationFilter,
                            hint: Text(
                              appTr('Tất cả đời'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            decoration: fieldDecoration(
                              appTr('Thế hệ'),
                              Icons.filter_list,
                            ),
                            isExpanded: true,
                            items: [
                              DropdownMenuItem(
                                value: null,
                                child: Text(
                                  appTr('Tất cả đời'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              for (int g = 1; g <= 10; g++)
                                DropdownMenuItem(
                                  value: g,
                                  child: Text(appTr('Đời $g')),
                                ),
                            ],
                            onChanged: (value) {
                              setState(() => _selectedGenerationFilter = value);
                              _onSearchChanged(_searchController.text);
                            },
                          ),
                        ),
                        if (session.canTransferGenealogyNodes)
                          OutlinedButton.icon(
                            style: outline,
                            onPressed: () => _showTransferDialog(tree),
                            icon: const Icon(Icons.swap_horiz, size: 18),
                            label: Text(appTr('Điều Chuyển')),
                          ),
                        if (events != null)
                          SizedBox(
                            width: 220,
                            child: DropdownButtonFormField<String?>(
                              menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
                              borderRadius: AppTheme.dropdownBorderRadius,
                              dropdownColor: AppColors.surface,
                              style: AppTheme.dropdownTextStyle,
                              icon: AppTheme.dropdownIcon,
                              key: ValueKey(selectedEvent?.eventId),
                              initialValue: selectedEvent?.eventId,
                              hint: Text(appTr('Tất cả sự kiện')),
                              decoration: fieldDecoration(
                                appTr('Sự kiện'),
                                Icons.event_outlined,
                              ),
                              isExpanded: true,
                              items: [
                                DropdownMenuItem(
                                  value: null,
                                  child: Text(appTr('Tất cả sự kiện')),
                                ),
                                for (final event in events)
                                  DropdownMenuItem(
                                    value: event.eventId,
                                    child: Text(
                                      event.eventName,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                              onChanged: (id) =>
                                  contributionActions.setEventFilter(
                                    eventId: id,
                                    eventName: ref
                                        .read(eventListProvider)
                                        .events
                                        .firstWhereOrNull(
                                          (event) => event.eventId == id,
                                        )
                                        ?.eventName,
                                  ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
                if (_showSearchOverlay) ...[
                  const SizedBox(height: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 160),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: _searchResults.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final member = _searchResults[index];
                        return ListTile(
                          dense: true,
                          leading: const Icon(
                            Icons.person_outline,
                            color: accent,
                          ),
                          title: Text(member.fullName),
                          subtitle: Text(
                            appTr(
                              'Đời ${member.generation} · ${member.branchName ?? member.memberId}',
                            ),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () =>
                              _selectSearchResult(member, tree, isWide),
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  BranchTreeNodeDto? _findDemographicsBranch(
    BranchTreeNodeDto node,
    String id,
  ) {
    if (node.branchId == id) return node;
    for (final child in node.children) {
      final match = _findDemographicsBranch(child, id);
      if (match != null) return match;
    }
    return null;
  }

  Future<void> _refreshAfterDemographics() async {
    _searchDebounce?.cancel();
    final revision = ++_searchRevision;
    final query = _searchController.text.trim();
    final results =
        query.isEmpty &&
            _selectedGenerationFilter == null &&
            _selectedBranchFilter == null
        ? <MemberSearchDto>[]
        : await ref
              .read(genealogyRepositoryProvider)
              .searchMembers(
                keyword: query.isEmpty ? null : query,
                generation: _selectedGenerationFilter,
                branchId: _selectedBranchFilter,
              );
    if (!mounted || revision != _searchRevision) return;
    setState(() {
      _selectedMember = null;
      _searchResults = results;
      _isSearching = false;
      _showSearchOverlay = results.isNotEmpty;
    });
  }

  void _handleSelectBranch(
    String branchId,
    BranchUiDetail detail,
    bool isWide, {
    BranchMemberItem? member,
  }) {
    setState(() {
      _selectedBranchId = branchId;
      _selectedMember = member;
      _isSidebarOpen = true;
    });

    if (!isWide) {
      final session = ref.read(dualRbacSessionProvider);
      final auth = ref.read(authStateProvider);
      final isClanHead =
          session.isClanHead ||
          session.isAdmin ||
          auth.user?.roles.contains('ROLE_CLAN_HEAD') == true ||
          auth.user?.roles.contains('ROLE_ADMIN') == true;

      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) => FractionallySizedBox(
          heightFactor: 0.85,
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Consumer(
              builder: (context, sheetRef, _) {
                final members = sheetRef.watch(branchMembersProvider(branchId));
                return BranchDetailSidebar(
                  isMobileSheet: true,
                  onMemberUpdated: _refreshAfterDemographics,
                  branch: detail.copyWith(
                    members: member != null
                        ? [member]
                        : members.value ?? detail.members,
                    representative:
                        member?.fullName ??
                        members.value
                            ?.where(
                              (m) => m.memberId == detail.representativeId,
                            )
                            .firstOrNull
                            ?.fullName,
                  ),
                  onClose: () => Navigator.of(ctx).pop(),
                  onEdit: (member == null && detail.isRoot && isClanHead)
                      ? () => context.push('/branches/root/edit')
                      : null,
                );
              },
            ),
          ),
        ),
      );
    }
  }

  void _openMemberDetails(
    String branchId,
    BranchUiDetail branch,
    BranchMemberItem member,
  ) {
    _handleSelectBranch(
      branchId,
      branch.copyWith(
        name: appTr('Hồ sơ ${member.fullName}'),
        members: [member],
        representative: member.fullName,
      ),
      MediaQuery.sizeOf(context).width >= 900,
      member: member,
    );
  }

  String _shortBranchTag(String branchName) {
    final trimmed = branchName.trim();
    if (trimmed.isEmpty) return 'Chi';
    if (trimmed.toLowerCase().contains(appTr('chi gốc')) ||
        trimmed.toLowerCase().contains(appTr('đại tôn'))) {
      return appTr('Chi gốc');
    }
    final split = trimmed.split(RegExp(r'\s+[-—–]\s+'));
    return split.first.trim().isNotEmpty ? split.first.trim() : trimmed;
  }

  String _formatMemberLifespan(BranchMemberItem m, {String? fallback}) {
    if (!m.isDateOfBirthRestricted && m.dateOfBirth != null) {
      final birthYear = m.dateOfBirth!.year;
      if (m.isDeceased) {
        if (m.deathDate != null) {
          return '$birthYear – ${m.deathDate!.year}';
        }
        if (m.deathDateLunar != null && m.deathDateLunar!.trim().isNotEmpty) {
          return appTr('$birthYear • Mất ${m.deathDateLunar!.trim()}');
        }
        return appTr('$birthYear – Đã mất');
      }
      return 'Sinh $birthYear';
    }
    if (m.birthDeathInfo != null && m.birthDeathInfo!.trim().isNotEmpty) {
      return m.birthDeathInfo!.trim();
    }
    return fallback ??
        (m.isDeceased ? appTr('Đã mất') : appTr('Đời ${m.generation}'));
  }

  GenealogyTreeDisplayNode _buildMemberLeafNode(
    BranchMemberItem member, {
    required String branchId,
    required String branchName,
    required BranchUiDetail branchDetail,
    String? pillLabelOverride,
    bool isCurrentUser = false,
    List<GenealogyTreeDisplayNode> children = const [],
  }) {
    final descendantCount = _countRealDescendants(children);
    return GenealogyTreeDisplayNode(
      id: member.memberId,
      kind: GenealogyDisplayNodeKind.memberLeaf,
      pillLabel: pillLabelOverride ?? appTr('Đời ${member.generation}'),
      fullName: member.fullName,
      subtitle: _formatMemberLifespan(member),
      branchName: branchName,
      branchId: branchId,
      memberId: member.memberId,
      avatarUrl: member.avatarUrl,
      generation: member.generation,
      isDeceased: member.isDeceased,
      isCurrentUser: isCurrentUser,
      descendantCount: descendantCount,
      branchDetail: branchDetail,
      member: member,
      children: children,
    );
  }

  int _countRealDescendants(List<GenealogyTreeDisplayNode> nodes) {
    var total = 0;
    for (final n in nodes) {
      if (n.kind == GenealogyDisplayNodeKind.generationBridge) {
        total += _countRealDescendants(n.children);
      } else {
        total += 1 + _countRealDescendants(n.children);
      }
    }
    return total;
  }

  /// Xây dựng danh sách cây con theo quan hệ `parentMemberId` trong một tập thành viên.
  List<GenealogyTreeDisplayNode> _buildMemberHierarchies(
    List<BranchMemberItem> members, {
    required String branchId,
    required String branchName,
    required BranchUiDetail branchDetail,
    required String currentMemberId,
    String? Function(BranchMemberItem member)? pillBuilder,
  }) {
    final byId = {for (final m in members) m.memberId: m};
    final childrenByParentId = <String, List<BranchMemberItem>>{};
    final attachedToParent = <String>{};

    for (final m in members) {
      final parentId = m.parentMemberId;
      if (parentId == null || parentId == m.memberId) continue;
      final parent = byId[parentId];
      if (parent != null && m.generation == parent.generation + 1) {
        childrenByParentId.putIfAbsent(parentId, () => []).add(m);
        attachedToParent.add(m.memberId);
      }
    }

    GenealogyTreeDisplayNode buildSubtree(
      BranchMemberItem m,
      Set<String> activePath,
    ) {
      final rawChildren = [...(childrenByParentId[m.memberId] ?? const [])]
        ..sort((a, b) => a.fullName.compareTo(b.fullName));
      final nextPath = {...activePath, m.memberId};
      final childNodes = <GenealogyTreeDisplayNode>[
        for (final child in rawChildren)
          if (!nextPath.contains(child.memberId)) buildSubtree(child, nextPath),
      ];
      final isSelf =
          currentMemberId.isNotEmpty && currentMemberId == m.memberId;
      return _buildMemberLeafNode(
        m,
        branchId: branchId,
        branchName: branchName,
        branchDetail: branchDetail,
        pillLabelOverride: pillBuilder?.call(m),
        isCurrentUser: isSelf,
        children: childNodes,
      );
    }

    final topLevel =
        members.where((m) => !attachedToParent.contains(m.memberId)).toList()
          ..sort((a, b) {
            final genCmp = a.generation.compareTo(b.generation);
            return genCmp != 0 ? genCmp : a.fullName.compareTo(b.fullName);
          });

    return [for (final m in topLevel) buildSubtree(m, const {})];
  }

  /// Đẩy các nhánh thành viên bị nhảy đời (VD Đời 4, Đời 5 chưa khai báo cha/mẹ dưới Chi Đời 2)
  /// qua các nút trung gian [GenerationBridgeNode] để mọi thành viên cùng Đời luôn thẳng hàng ngang.
  List<GenealogyTreeDisplayNode> _alignNodesToTier({
    required List<GenealogyTreeDisplayNode> nodes,
    required int expectedGeneration,
    required String scopeKey,
    required String branchId,
    required String branchName,
    required BranchUiDetail branchDetail,
  }) {
    if (nodes.isEmpty) return const [];

    final directNodes = <GenealogyTreeDisplayNode>[];
    final deeperNodes = <GenealogyTreeDisplayNode>[];

    for (final node in nodes) {
      if (node.generation <= expectedGeneration) {
        directNodes.add(node);
      } else {
        deeperNodes.add(node);
      }
    }

    if (deeperNodes.isEmpty) {
      return directNodes;
    }

    final bridgedChildren = _alignNodesToTier(
      nodes: deeperNodes,
      expectedGeneration: expectedGeneration + 1,
      scopeKey: scopeKey,
      branchId: branchId,
      branchName: branchName,
      branchDetail: branchDetail,
    );

    final bridgeNode = GenealogyTreeDisplayNode(
      id: '${scopeKey}__BRIDGE_GEN_$expectedGeneration',
      kind: GenealogyDisplayNodeKind.generationBridge,
      pillLabel: appTr('Đời $expectedGeneration'),
      fullName: appTr('Đời Thứ $expectedGeneration'),
      subtitle: appTr('Chưa rõ cha/mẹ'),
      branchName: branchName,
      branchId: branchId,
      generation: expectedGeneration,
      descendantCount: _countRealDescendants(bridgedChildren),
      branchDetail: branchDetail,
      children: bridgedChildren,
    );

    return [...directNodes, bridgeNode];
  }

  ({
    GenealogyTreeDisplayNode branchNode,
    List<GenealogyTreeDisplayNode> sameTierSiblings,
  })
  _buildChildBranchDisplayNode(
    BranchTreeNodeDto child, {
    required String currentMemberId,
    required DualRbacSession session,
  }) {
    final childMembers =
        ref.watch(branchMembersProvider(child.branchId)).value ??
        const <BranchMemberItem>[];

    final BranchMemberItem? childRepMember =
        childMembers.firstWhereOrNull(
          (m) =>
              child.representativeId != null &&
              m.memberId == child.representativeId,
        ) ??
        childMembers.firstWhereOrNull(
          (m) =>
              m.roleInBranch.contains(appTr('Trưởng')) ||
              m.generation == child.generationLevel,
        ) ??
        childMembers.firstOrNull;

    final effectiveRepresentative =
        (child.representativeName != null &&
            child.representativeName!.trim().isNotEmpty)
        ? child.representativeName!
        : (childRepMember?.fullName ?? appTr('Chưa cập nhật'));

    final isChildCurrentUser =
        currentMemberId.isNotEmpty && currentMemberId == child.representativeId;

    final childUiDetail = BranchUiDetail(
      id: child.branchId,
      name: child.branchName,
      badge: isChildCurrentUser
          ? appTr('★ VỊ TRÍ CỦA BẠN • TRƯỞNG CHI')
          : appTr('Chi ${child.branchName} • Đời ${child.generationLevel}'),
      code: child.branchId,
      representative: effectiveRepresentative,
      representativeSubtext: appTr(
        'Đại diện Chi • Đời ${child.generationLevel}',
      ),
      representativeId: child.representativeId,
      memberCount: child.memberCount,
      activatedMemberCount: childMembers.where((m) => m.isActivated).isNotEmpty
          ? childMembers.where((m) => m.isActivated).length
          : child.memberCount,
      fundAmount: '0 đ',
      description: appTr('Chi nhánh trực thuộc phả hệ dòng họ.'),
      members: childMembers,
      isRoot: false,
      generationLevel: child.generationLevel,
    );

    final shortTag = _shortBranchTag(child.branchName);
    final subMembers =
        childMembers
            .where(
              (m) =>
                  m.memberId != childRepMember?.memberId &&
                  m.memberId != child.representativeId &&
                  m.fullName != effectiveRepresentative,
            )
            .toList()
          ..sort((a, b) {
            final genCmp = a.generation.compareTo(b.generation);
            return genCmp != 0 ? genCmp : a.fullName.compareTo(b.fullName);
          });

    final memberTrees = _buildMemberHierarchies(
      subMembers,
      branchId: child.branchId,
      branchName: child.branchName,
      branchDetail: childUiDetail,
      currentMemberId: currentMemberId,
      pillBuilder: (m) => m.generation <= child.generationLevel
          ? appTr('Đời ${m.generation} • $shortTag')
          : appTr('Đời ${m.generation}'),
    );

    // Thành viên cùng đời với Chi (legacy) được nâng lên ngang hàng Chi ở nhánh cha,
    // còn thành viên Đời >= child.generationLevel + 1 đi xuống các tầng dưới của Chi.
    final sameTierSiblings = memberTrees
        .where((n) => n.generation <= child.generationLevel)
        .toList();
    final descendantMemberTrees = memberTrees
        .where((n) => n.generation > child.generationLevel)
        .toList();

    final childBranchResults = [
      for (final grandChild in child.children)
        _buildChildBranchDisplayNode(
          grandChild,
          currentMemberId: currentMemberId,
          session: session,
        ),
    ];

    final directAndDescendantNodes = <GenealogyTreeDisplayNode>[
      ...descendantMemberTrees,
      for (final res in childBranchResults) ...[
        res.branchNode,
        ...res.sameTierSiblings,
      ],
    ];

    final alignedChildren = _alignNodesToTier(
      nodes: directAndDescendantNodes,
      expectedGeneration: child.generationLevel + 1,
      scopeKey: child.branchId,
      branchId: child.branchId,
      branchName: child.branchName,
      branchDetail: childUiDetail,
    );

    final computedDescendantCount = _countRealDescendants(alignedChildren);
    final descendantCount = computedDescendantCount > 0
        ? computedDescendantCount
        : math.max(0, child.memberCount - 1);

    final canTransferThisBranch =
        session.canTransferGenealogyNodes &&
        session.canManageBranch(
          branchId: child.branchId,
          representativeId: child.representativeId,
          representativeName: effectiveRepresentative,
        );

    final branchNode = GenealogyTreeDisplayNode(
      id: child.branchId,
      kind: GenealogyDisplayNodeKind.branchHead,
      pillLabel: appTr('Đời Thứ ${child.generationLevel} • $shortTag'),
      fullName: effectiveRepresentative,
      subtitle: appTr('Đại diện $shortTag'),
      branchName: child.branchName,
      branchId: child.branchId,
      memberId: childRepMember?.memberId ?? child.representativeId,
      avatarUrl: childRepMember?.avatarUrl,
      generation: child.generationLevel,
      isDeceased: childRepMember?.isDeceased ?? false,
      isCurrentUser: isChildCurrentUser,
      descendantCount: descendantCount,
      branchDetail: childUiDetail,
      member: childRepMember,
      children: alignedChildren,
      canTransfer: canTransferThisBranch,
    );

    return (branchNode: branchNode, sameTierSiblings: sameTierSiblings);
  }

  GenealogyTreeDisplayNode _buildDisplayTree({
    required BranchTreeNodeDto tree,
    required BranchUiDetail rootUiDetail,
    required List<BranchMemberItem> rootMembers,
    required bool isRootCurrentUser,
    required String currentMemberId,
    required DualRbacSession session,
  }) {
    final foundingAncestor = rootMembers.firstWhereOrNull(
      (m) =>
          m.generation == 1 &&
          m.isDeceased &&
          m.memberId != tree.representativeId &&
          m.fullName != rootUiDetail.representative,
    );

    final rootRepMember = rootMembers.firstWhereOrNull(
      (m) =>
          (tree.representativeId != null &&
              m.memberId == tree.representativeId) ||
          m.fullName == rootUiDetail.representative,
    );

    final childBranchResults = [
      for (final child in tree.children)
        _buildChildBranchDisplayNode(
          child,
          currentMemberId: currentMemberId,
          session: session,
        ),
    ];

    final rootChildNodes = <GenealogyTreeDisplayNode>[
      for (final res in childBranchResults) ...[
        res.branchNode,
        ...res.sameTierSiblings,
      ],
    ];

    if (foundingAncestor != null) {
      final rootExtraMembers =
          rootMembers
              .where(
                (m) =>
                    m.memberId != foundingAncestor.memberId &&
                    m.memberId != rootRepMember?.memberId &&
                    m.memberId != tree.representativeId &&
                    m.fullName != rootUiDetail.representative,
              )
              .toList()
            ..sort((a, b) {
              final genCmp = a.generation.compareTo(b.generation);
              return genCmp != 0 ? genCmp : a.fullName.compareTo(b.fullName);
            });

      final daiTonGen = rootRepMember?.generation ?? 2;
      final daiTonMemberTrees = _buildMemberHierarchies(
        rootExtraMembers,
        branchId: tree.branchId,
        branchName: tree.branchName,
        branchDetail: rootUiDetail,
        currentMemberId: currentMemberId,
      );

      final alignedDaiTonChildren = _alignNodesToTier(
        nodes: daiTonMemberTrees,
        expectedGeneration: daiTonGen + 1,
        scopeKey: '${tree.branchId}__DAI_TON',
        branchId: tree.branchId,
        branchName: tree.branchName,
        branchDetail: rootUiDetail,
      );

      final daiTonDescendants = alignedDaiTonChildren.isNotEmpty
          ? _countRealDescendants(alignedDaiTonChildren)
          : math.max(0, tree.memberCount - 2);

      final daiTonNode = GenealogyTreeDisplayNode(
        id: '${tree.branchId}__DAI_TON',
        kind: GenealogyDisplayNodeKind.branchHead,
        pillLabel: appTr(
          'Đời Thứ $daiTonGen • ${_shortBranchTag(tree.branchName)}',
        ),
        fullName: rootUiDetail.representative,
        subtitle: appTr('Trưởng Tộc'),
        branchName: tree.branchName,
        branchId: tree.branchId,
        memberId: rootRepMember?.memberId ?? tree.representativeId,
        avatarUrl: rootRepMember?.avatarUrl,
        generation: daiTonGen,
        isDeceased: rootRepMember?.isDeceased ?? false,
        isCurrentUser: isRootCurrentUser,
        descendantCount: daiTonDescendants,
        branchDetail: rootUiDetail,
        member: rootRepMember,
        children: alignedDaiTonChildren,
      );

      final rootChildren = [daiTonNode, ...rootChildNodes];
      final rootDescendants = _countRealDescendants(rootChildren);

      return GenealogyTreeDisplayNode(
        id: tree.branchId,
        kind: GenealogyDisplayNodeKind.rootAncestor,
        rootTag: appTr('Cụ tổ'),
        fullName: foundingAncestor.fullName,
        subtitle: _formatMemberLifespan(
          foundingAncestor,
          fallback: tree.branchName,
        ),
        branchName: tree.branchName,
        branchId: tree.branchId,
        memberId: foundingAncestor.memberId,
        avatarUrl: foundingAncestor.avatarUrl,
        generation: foundingAncestor.generation,
        isDeceased: true,
        isCurrentUser: false,
        descendantCount: rootDescendants,
        branchDetail: rootUiDetail,
        member: foundingAncestor,
        children: rootChildren,
      );
    }

    final fallbackExtraMembers =
        rootMembers
            .where(
              (m) =>
                  m.memberId != rootRepMember?.memberId &&
                  m.memberId != tree.representativeId &&
                  m.fullName != rootUiDetail.representative,
            )
            .toList()
          ..sort((a, b) {
            final genCmp = a.generation.compareTo(b.generation);
            return genCmp != 0 ? genCmp : a.fullName.compareTo(b.fullName);
          });

    final fallbackMemberTrees = _buildMemberHierarchies(
      fallbackExtraMembers,
      branchId: tree.branchId,
      branchName: tree.branchName,
      branchDetail: rootUiDetail,
      currentMemberId: currentMemberId,
    );

    final alignedFallbackChildren = _alignNodesToTier(
      nodes: [...fallbackMemberTrees, ...rootChildNodes],
      expectedGeneration: (rootRepMember?.generation ?? 1) + 1,
      scopeKey: tree.branchId,
      branchId: tree.branchId,
      branchName: tree.branchName,
      branchDetail: rootUiDetail,
    );

    final rootDescendants = _countRealDescendants(alignedFallbackChildren);

    return GenealogyTreeDisplayNode(
      id: tree.branchId,
      kind: GenealogyDisplayNodeKind.rootAncestor,
      rootTag: isRootCurrentUser
          ? appTr('★ VỊ TRÍ CỦA BẠN • TRƯỞNG TỘC')
          : appTr('Cụ tổ'),
      fullName: rootUiDetail.representative,
      subtitle: rootRepMember != null
          ? _formatMemberLifespan(rootRepMember, fallback: tree.branchName)
          : tree.branchName,
      branchName: tree.branchName,
      branchId: tree.branchId,
      memberId: rootRepMember?.memberId ?? tree.representativeId,
      avatarUrl: rootRepMember?.avatarUrl,
      generation: rootRepMember?.generation ?? 1,
      isDeceased: rootRepMember?.isDeceased ?? false,
      isCurrentUser: isRootCurrentUser,
      descendantCount: rootDescendants,
      branchDetail: rootUiDetail,
      member: rootRepMember,
      children: alignedFallbackChildren,
    );
  }
}

class _CreateChildBranchDialog extends StatefulWidget {
  const _CreateChildBranchDialog();

  @override
  State<_CreateChildBranchDialog> createState() =>
      _CreateChildBranchDialogState();
}

class _CreateChildBranchDialogState extends State<_CreateChildBranchDialog> {
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() != true) {
      return;
    }
    Navigator.of(context).pop(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(appTr('Tạo nhánh con')),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          decoration: InputDecoration(
            labelText: appTr('Tên nhánh'),
            hintText: appTr('VD: Chi 2 - Nhánh Giáp'),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return appTr('Vui lòng nhập tên chi nhánh');
            }
            return null;
          },
          onFieldSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(appTr('Hủy')),
        ),
        FilledButton(onPressed: _submit, child: Text(appTr('Tạo'))),
      ],
    );
  }
}
