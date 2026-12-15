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
import '../widgets/genealogy_tree_skeleton.dart';
import '../../../auth/presentation/providers/auth_state_provider.dart';
import '../../../shared/presentation/widgets/heritage_nav_bar.dart';
import '../../../genealogy/presentation/providers/genealogy_providers.dart';
import '../../../genealogy/presentation/widgets/branch_detail_sidebar.dart';
import '../../../genealogy/presentation/widgets/transfer_node_dialog.dart';
import '../../../genealogy/data/models/branch_models.dart';
import '../../../genealogy/data/repositories/genealogy_repository_impl.dart';
import '../../../contribution/presentation/providers/branch_recursive_contribution_providers.dart';
import '../../../contribution/presentation/widgets/branch_contribution_pill.dart';
import '../../../event/presentation/providers/event_providers.dart';
import '../../../../core/theme/app_theme.dart';

/// Họa sĩ vẽ nhánh phả hệ bằng đường cong Cubic Bezier mềm mại chuẩn Sơn Mài & Hoàng Kim.
class TreeForkPainter extends CustomPainter {
  final Color color;
  final Color nodeDotColor;
  final double strokeWidth;
  final List<double>? dropXs;

  const TreeForkPainter({
    required this.color,
    this.nodeDotColor = AppColors.gold,
    this.strokeWidth = 2.0,
    this.dropXs,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withAlpha(185)
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final centerX = size.width / 2;
    final targets = (dropXs != null && dropXs!.isNotEmpty)
        ? dropXs!
        : <double>[0.0, size.width];

    for (final targetX in targets) {
      final path = Path()
        ..moveTo(centerX, 0)
        ..cubicTo(
          centerX,
          size.height * 0.56,
          targetX,
          size.height * 0.44,
          targetX,
          size.height,
        );
      canvas.drawPath(path, paint);
    }

    final dotPaint = Paint()
      ..color = nodeDotColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(centerX, size.height * 0.24), 4.0, dotPaint);
  }

  @override
  bool shouldRepaint(covariant TreeForkPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.nodeDotColor != nodeDotColor ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.dropXs != dropXs;
}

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
  static const _rootCardWidth = 360.0;
  static const _branchCardWidth = 320.0;
  static const _branchSpacing = 32.0;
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
      }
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
        roleInBranch: 'Đời ${member.generation}',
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
          'Đã định vị & làm nổi bật: ${member.fullName} (Đời ${member.generation})',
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
                      fontFamily: 'Merriweather',
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1C1C1A),
                    ),
                  ),
                  Text(
                    detail.badge,
                    style: const TextStyle(
                      fontFamily: 'JetBrains Mono',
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
            _popoverRow(Icons.person, 'Người đại diện', detail.representative),
            const SizedBox(height: 8),
            _popoverRow(
              Icons.groups,
              'Tổng thành viên',
              '${detail.memberCount} thành viên (${detail.activatedMemberCount} đã kích hoạt)',
            ),
            const SizedBox(height: 8),
            _popoverRow(Icons.qr_code, 'Mã chi phái', detail.code),
            const SizedBox(height: 8),
            _popoverRow(Icons.info_outline, 'Mô tả', detail.description),
          ],
        ),
        actions: [
          if (canManageThisBranch)
            OutlinedButton.icon(
              onPressed: () {
                Navigator.of(ctx).pop();
                _showTransferDialog(rootTree, initialBranchId: detail.id);
              },
              icon: const Icon(Icons.swap_horiz, size: 16),
              label: const Text('Điều Chuyển Nhánh'),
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
            child: const Text('Xem Danh Sách'),
          ),
        ],
      ),
    );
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
                fontFamily: 'Plus Jakarta Sans',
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

    final currentUserName = authState.user?.fullName.isNotEmpty == true
        ? authState.user!.fullName
        : (session.fullName.isNotEmpty ? session.fullName : '');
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
                        'Lỗi tải cây phả hệ: $err',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 14,
                          color: Color(0xFFBA1A1A),
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () => ref.refresh(branchTreeProvider),
                        icon: const Icon(Icons.refresh, size: 18),
                        label: const Text('Thử lại'),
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
                              : 'Chưa cập nhật'));

                // Xác định nhánh được chọn để hiển thị ở Sidebar
                final BranchUiDetail selectedDetail;
                if (_selectedMember != null) {
                  selectedDetail = BranchUiDetail(
                    id: activeBranchId,
                    name: 'Hồ Sơ: ${_selectedMember!.fullName}',
                    badge: 'ĐỜI ${_selectedMember!.generation}',
                    code: _selectedMember!.memberId,
                    representative: _selectedMember!.fullName,
                    representativeId: _findDemographicsBranch(
                      tree,
                      activeBranchId,
                    )?.representativeId,
                    representativeSubtext:
                        _selectedMember!.birthDeathInfo ??
                        'Thành viên Đời ${_selectedMember!.generation}',
                    memberCount: 1,
                    activatedMemberCount: _selectedMember!.isActivated ? 1 : 0,
                    fundAmount: '0 đ',
                    description:
                        'Hồ sơ thành viên chính thức thuộc phả hệ dòng họ ${tree.clanName}.',
                    members: [_selectedMember!],
                    isRoot: false,
                  );
                } else if (activeBranchId == tree.branchId) {
                  final isRootCurrentUser =
                      isClanHead ||
                      currentMemberId == tree.representativeId ||
                      currentUserName == tree.representativeName ||
                      currentUserName == effectiveRootRepresentative;
                  selectedDetail = BranchUiDetail(
                    id: tree.branchId,
                    name: tree.branchName,
                    badge: isRootCurrentUser
                        ? '★ VỊ TRÍ CỦA BẠN • TRƯỞNG TỘC'
                        : 'CỤ KHỞI TỔ • ĐỜI 1',
                    code: tree.branchId,
                    representative: effectiveRootRepresentative,
                    representativeSubtext: 'Trưởng Tộc • Đại diện Dòng họ',
                    representativeId: tree.representativeId,
                    memberCount: tree.memberCount,
                    activatedMemberCount:
                        rootMembers.where((m) => m.isActivated).isNotEmpty
                        ? rootMembers.where((m) => m.isActivated).length
                        : tree.memberCount,
                    fundAmount: '0 đ',
                    description: rootBranchState.branch?.description ?? 'Chi nhánh gốc khởi lập gia phả dòng họ, nơi quy tụ toàn thể con cháu.',
                    successionChain: [effectiveRootRepresentative],
                    members: rootMembers,
                    isRoot: true,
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
                                      m.roleInBranch.contains('Trưởng') ||
                                      m.generation == childNode.generationLevel,
                                )
                                ?.fullName ??
                            (childMembers.isNotEmpty
                                ? childMembers.first.fullName
                                : 'Chưa cập nhật'));

                  final isChildCurrentUser =
                      currentMemberId == childNode.representativeId ||
                      currentUserName == childNode.representativeName ||
                      currentUserName == effectiveChildRep;

                  selectedDetail = BranchUiDetail(
                    id: childNode.branchId,
                    name: childNode.branchName,
                    badge: isChildCurrentUser
                        ? '★ VỊ TRÍ CỦA BẠN • TRƯỞNG CHI'
                        : 'Chi ${childNode.branchName} • Đời ${childNode.generationLevel}',
                    code: childNode.branchId,
                    representative: effectiveChildRep,
                    representativeSubtext:
                        'Đại diện Chi • Đời ${childNode.generationLevel}',
                    representativeId: childNode.representativeId,
                    memberCount: childNode.memberCount,
                    activatedMemberCount:
                        activeBranchMembers
                            .where((m) => m.isActivated)
                            .isNotEmpty
                        ? activeBranchMembers.where((m) => m.isActivated).length
                        : childNode.memberCount,
                    fundAmount: '0 đ',
                    description:
                        'Chi nhánh trực thuộc phả hệ dòng họ ${tree.clanName}.',
                    successionChain: [
                      effectiveRootRepresentative,
                      effectiveChildRep,
                    ],
                    members: activeBranchMembers,
                    isRoot: false,
                  );
                }

                final isRootCurrentUser =
                    isClanHead ||
                    currentMemberId == tree.representativeId ||
                    currentUserName == tree.representativeName ||
                    currentUserName == effectiveRootRepresentative;

                final rootUiDetail = BranchUiDetail(
                  id: tree.branchId,
                  name: tree.branchName,
                  badge: isRootCurrentUser
                      ? '★ VỊ TRÍ CỦA BẠN • TRƯỞNG TỘC'
                      : 'CỤ KHỞI TỔ • ĐỜI 1',
                  code: tree.branchId,
                  representative: effectiveRootRepresentative,
                  representativeSubtext: 'Trưởng Tộc • Đại diện Dòng họ',
                  representativeId: tree.representativeId,
                  memberCount: tree.memberCount,
                  activatedMemberCount:
                      rootMembers.where((m) => m.isActivated).isNotEmpty
                      ? rootMembers.where((m) => m.isActivated).length
                      : tree.memberCount,
                  fundAmount: '0 đ',
                  description: rootBranchState.branch?.description ?? 'Chi nhánh gốc khởi lập gia phả dòng họ, nơi quy tụ toàn thể con cháu.',
                  members: rootMembers,
                  isRoot: true,
                );

                final rootSubMembers =
                    rootMembers
                        .where(
                          (m) =>
                              m.fullName != rootUiDetail.representative &&
                              m.memberId != tree.representativeId,
                        )
                        .toList()
                      ..sort((a, b) => a.generation.compareTo(b.generation));
                final totalColumns =
                    (rootSubMembers.isNotEmpty ? 1 : 0) + tree.children.length;

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // VÙNG CANVAS HIỂN THỊ CÂY PHẢ HỆ
                    Expanded(
                      child: Stack(
                        children: [
                          Column(
                            children: [
                              _buildTreeToolbar(tree, isWide),

                              // CANVAS INTERACTIVE VIEWER HỖ TRỢ PAN & ZOOM (US-29, Task #110)
                              Expanded(
                                child: CustomPaint(
                                  painter: const _DotGridPainter(),
                                  child: LayoutBuilder(
                                    builder: (context, constraints) {
                                      final branchWidth =
                                          totalColumns * _branchCardWidth +
                                          math.max(0, totalColumns - 1) *
                                              _branchSpacing;
                                      _layoutCanvas(
                                        constraints.biggest,
                                        math.max(_rootCardWidth, branchWidth),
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
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              // ROOT ANCESTOR NODE
                                              _buildRootAncestorCard(
                                                context: context,
                                                detail: rootUiDetail,
                                                isSelected:
                                                    activeBranchId ==
                                                        tree.branchId &&
                                                    _selectedMember == null,
                                                isCurrentUser:
                                                    isRootCurrentUser,
                                                isHighlighted:
                                                    _highlightedBranchId ==
                                                    tree.branchId,
                                                isClanHead: isClanHead,
                                                onTap: () =>
                                                    _handleSelectBranch(
                                                      tree.branchId,
                                                      rootUiDetail,
                                                      isWide,
                                                    ),
                                                onShowPopover: () =>
                                                    _showNodePopover(
                                                      context,
                                                      rootUiDetail,
                                                      tree,
                                                    ),
                                              ),

                                              // HIỂN THỊ CÁC CỘT HẠ THỰC THẾ (GỒM THÀNH VIÊN CHI GỐC VÀ CÁC CHI NHÁNH CON)
                                              if (totalColumns > 0) ...[
                                                if (totalColumns == 1) ...[
                                                  Container(
                                                    width: 2,
                                                    height: 32,
                                                    color: AppColors.primary
                                                        .withAlpha(160),
                                                  ),
                                                  if (rootSubMembers.isNotEmpty)
                                                    _buildRootSubMembersColumn(
                                                      context: context,
                                                      members: rootSubMembers,
                                                      detail: rootUiDetail,
                                                      branchId: tree.branchId,
                                                      isWide: isWide,
                                                    )
                                                  else
                                                    _buildChildBranchColumn(
                                                      context: context,
                                                      child:
                                                          tree.children.first,
                                                      isWide: isWide,
                                                      currentMemberId:
                                                          currentMemberId,
                                                      currentUserName:
                                                          currentUserName,
                                                      activeBranchId:
                                                          activeBranchId,
                                                      rootTree: tree,
                                                    ),
                                                ] else ...[
                                                  // Nhiều nhánh (>= 2): Vẽ đường cong Bezier đến tâm từng cột
                                                  Builder(
                                                    builder: (ctx) {
                                                      final forkWidth =
                                                          branchWidth;
                                                      final dropXs = List.generate(
                                                        totalColumns,
                                                        (i) =>
                                                            i *
                                                                (_branchCardWidth +
                                                                    _branchSpacing) +
                                                            _branchCardWidth /
                                                                2,
                                                      );
                                                      return Column(
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        children: [
                                                          SizedBox(
                                                            width: forkWidth,
                                                            height: 44,
                                                            child: CustomPaint(
                                                              painter: TreeForkPainter(
                                                                color: AppColors
                                                                    .primary,
                                                                strokeWidth: 2,
                                                                dropXs: dropXs,
                                                              ),
                                                            ),
                                                          ),
                                                          Row(
                                                            mainAxisSize:
                                                                MainAxisSize
                                                                    .min,
                                                            crossAxisAlignment:
                                                                CrossAxisAlignment
                                                                    .start,
                                                            children: [
                                                              if (rootSubMembers
                                                                  .isNotEmpty) ...[
                                                                _buildRootSubMembersColumn(
                                                                  context:
                                                                      context,
                                                                  members:
                                                                      rootSubMembers,
                                                                  detail:
                                                                      rootUiDetail,
                                                                  branchId: tree
                                                                      .branchId,
                                                                  isWide:
                                                                      isWide,
                                                                ),
                                                                if (tree
                                                                    .children
                                                                    .isNotEmpty)
                                                                  const SizedBox(
                                                                    width: 32,
                                                                  ),
                                                              ],
                                                              for (
                                                                int i = 0;
                                                                i <
                                                                    tree
                                                                        .children
                                                                        .length;
                                                                i++
                                                              ) ...[
                                                                if (i > 0)
                                                                  const SizedBox(
                                                                    width: 32,
                                                                  ),
                                                                _buildChildBranchColumn(
                                                                  context:
                                                                      context,
                                                                  child: tree
                                                                      .children[i],
                                                                  isWide:
                                                                      isWide,
                                                                  currentMemberId:
                                                                      currentMemberId,
                                                                  currentUserName:
                                                                      currentUserName,
                                                                  activeBranchId:
                                                                      activeBranchId,
                                                                  rootTree:
                                                                      tree,
                                                                ),
                                                              ],
                                                            ],
                                                          ),
                                                        ],
                                                      );
                                                    },
                                                  ),
                                                ],
                                              ],
                                            ],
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
                                    tooltip: 'Phóng to (+)',
                                    icon: const Icon(
                                      Icons.add,
                                      size: 20,
                                      color: kPrimaryColor,
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () => _zoom(0.8),
                                    tooltip: 'Thu nhỏ (-)',
                                    icon: const Icon(
                                      Icons.remove,
                                      size: 20,
                                      color: kPrimaryColor,
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: _resetZoom,
                                    tooltip: 'Căn giữa cây phả hệ',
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
                                          ? 'Thu gọn bảng chi tiết'
                                          : 'Mở bảng chi tiết',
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
      vertical: isWide ? 10 : 6,
    );
    final buttonMinSize = Size(0, isWide ? 42 : 36);
    final buttonTextStyle = TextStyle(fontSize: isWide ? 13 : 12);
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
            'Tìm theo tên hoặc mã thành viên',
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
                    tooltip: 'Xóa tìm kiếm',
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
                                ? 'Thu Gọn Sơ Đồ'
                                : 'Hiện Đầy Đủ Cây (Tất Cả Đời)',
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
                                ? 'Ẩn Công Đức'
                                : 'Xem Công Đức Đệ Quy',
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
                            hint: const Text(
                              'Tất cả đời',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            decoration: fieldDecoration(
                              'Thế hệ',
                              Icons.filter_list,
                            ),
                            isExpanded: true,
                            items: [
                              const DropdownMenuItem(
                                value: null,
                                child: Text(
                                  'Tất cả đời',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              for (int g = 1; g <= 10; g++)
                                DropdownMenuItem(
                                  value: g,
                                  child: Text('Đời $g'),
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
                            label: const Text('Điều Chuyển'),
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
                              hint: const Text('Tất cả sự kiện'),
                              decoration: fieldDecoration(
                                'Sự kiện',
                                Icons.event_outlined,
                              ),
                              isExpanded: true,
                              items: [
                                const DropdownMenuItem(
                                  value: null,
                                  child: Text('Tất cả sự kiện'),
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
                            'Đời ${member.generation} · ${member.branchName ?? member.memberId}',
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
        name: 'Hồ sơ ${member.fullName}',
        members: [member],
        representative: member.fullName,
      ),
      MediaQuery.sizeOf(context).width >= 900,
      member: member,
    );
  }

  // 1. Thẻ Nhánh Gốc (Root Ancestor Node)
  Widget _buildRootAncestorCard({
    required BuildContext context,
    required BranchUiDetail detail,
    required bool isSelected,
    required bool isCurrentUser,
    required VoidCallback onTap,
    required VoidCallback onShowPopover,
    bool isHighlighted = false,
    bool isClanHead = false,
  }) {
    const kPrimaryColor = AppColors.primary;

    return InkWell(
      onTap: onTap,
      onDoubleTap: onShowPopover,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        key: const ValueKey('genealogy-root-card'),
        width: _rootCardWidth,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF2B1816), Color(0xFF4A1818)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isHighlighted
                ? const Color(0xFFFFD700)
                : AppColors.goldBright,
            width: isHighlighted
                ? 3
                : (isCurrentUser || isSelected ? 2.2 : 1.5),
          ),
          boxShadow: [
            BoxShadow(
              color: (isHighlighted || isCurrentUser)
                  ? AppColors.goldBright.withValues(
                      alpha: isHighlighted ? 0.35 : 0.22,
                    )
                  : Colors.black.withValues(alpha: 0.22),
              blurRadius: isHighlighted ? 20 : 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.goldBright,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            detail.badge,
                            style: const TextStyle(
                              fontFamily: AppTypography.sans,
                              fontFamilyFallback: ['Segoe UI Symbol', 'Arial'],
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: onShowPopover,
                        icon: const Icon(
                          Icons.info_outline,
                          color: Color(0xFFFDE8B9),
                          size: 18,
                        ),
                        tooltip: 'Xem tóm tắt (Popover)',
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: AppColors.goldBright,
                        child: const Icon(
                          Icons.person_outline,
                          color: AppColors.ink,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              detail.representative,
                              style: const TextStyle(
                                fontFamily: AppTypography.serif,
                                fontSize: 16.5,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              detail.name,
                              style: const TextStyle(
                                fontFamily: AppTypography.sans,
                                fontSize: 12.5,
                                color: Color(0xFFF6DFC9),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // [US-11] Thống kê đóng góp đệ quy trên Nhánh Gốc (Thủy Tổ)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: BranchContributionPill(
                branchId: detail.id,
                branchName: detail.name,
                isRootBranch: true,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.24),
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(16),
                ),
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '${detail.memberCount} Thành viên',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFFFDE8B9),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Wrap(
                    spacing: 4,
                    children: [
                      TextButton.icon(
                        onPressed: onShowPopover,
                        icon: const Icon(
                          Icons.visibility,
                          size: 14,
                          color: Colors.white,
                        ),
                        label: const Text(
                          'Tóm tắt',
                          style: TextStyle(fontSize: 11, color: Colors.white),
                        ),
                      ),
                      if (isClanHead) ...[
                        ElevatedButton.icon(
                          onPressed: () => context.push('/branches/root/edit'),
                          icon: const Icon(Icons.edit, size: 14),
                          label: const Text(
                            'Chỉnh sửa',
                            style: TextStyle(fontSize: 11),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: kPrimaryColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 1.1 Cột Thành Viên Chi Gốc (Đại Tôn) tiếp nối
  Widget _buildRootSubMembersColumn({
    required BuildContext context,
    required List<BranchMemberItem> members,
    required BranchUiDetail detail,
    required String branchId,
    required bool isWide,
  }) {
    const kPrimaryColor = AppColors.primary;
    const kBorderColor = AppColors.border;
    final isCollapsed = _collapsedBranchIds.contains('ROOT_SUBMEMBERS');

    return SizedBox(
      width: 320,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header card cho nhánh Chi Gốc (Đại Tôn)
          Container(
            width: 320,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _selectedBranchId == branchId && _selectedMember == null
                    ? kPrimaryColor
                    : kBorderColor,
                width: _selectedBranchId == branchId && _selectedMember == null
                    ? 2
                    : 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: const Color(0xFFD4A017)
                            .withValues(alpha: 0.15),
                        child: const Icon(
                          Icons.person_outline,
                          color: Color(0xFF8F482F),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2.5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.goldSoft,
                                borderRadius: BorderRadius.circular(5),
                                border: Border.all(
                                  color: AppColors.gold.withAlpha(90),
                                ),
                              ),
                              child: const Text(
                                'CHI GỐC • ĐẠI TÔN',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.goldText,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Hậu Duệ Chi Gốc',
                              style: TextStyle(
                                fontFamily: AppTypography.serif,
                                fontSize: 14.5,
                                fontWeight: FontWeight.bold,
                                color: AppColors.ink,
                              ),
                            ),
                            Text(
                              '${members.length} thành viên tiếp nối',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.inkSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          isCollapsed
                              ? Icons.add_circle_outline
                              : Icons.remove_circle_outline,
                          color: kPrimaryColor,
                          size: 20,
                        ),
                        tooltip: isCollapsed ? 'Mở rộng' : 'Thu gọn',
                        onPressed: () {
                          setState(() {
                            if (isCollapsed) {
                              _collapsedBranchIds.remove('ROOT_SUBMEMBERS');
                            } else {
                              _collapsedBranchIds.add('ROOT_SUBMEMBERS');
                            }
                          });
                        },
                      ),
                    ],
                  ),
                ),
                InkWell(
                  onTap: () {
                    setState(() {
                      _selectedBranchId = branchId;
                      _selectedMember = null;
                      _isSidebarOpen = true;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: const BoxDecoration(
                      border: Border(top: BorderSide(color: Color(0xFFF0EDEB))),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Xem bảng chi tiết chi',
                          style: TextStyle(
                            fontFamily: 'Plus Jakarta Sans',
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: kPrimaryColor,
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward,
                          size: 14,
                          color: kPrimaryColor,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Danh sách thành viên Chi Gốc (Quản Trị Viên, Nguyễn Văn QA Role, Nguyễn Thị E2E Join, ...)
          if (!isCollapsed && _isFullTreeExpanded) ...[
            for (final member in members) ...[
              Container(width: 2, height: 16, color: kPrimaryColor),
              _buildSubGenerationCard(
                generation: 'Đời ${member.generation}',
                title: member.fullName,
                subtitle:
                    member.birthDeathInfo ??
                    (member.generation == 1
                        ? 'Khởi Tổ / Tiền Hiền'
                        : 'Thành viên Chi Gốc'),
                color: kPrimaryColor,
                isSelected: _selectedMember?.memberId == member.memberId,
                isHighlighted: _highlightedMemberId == member.memberId,
                onTap: () => _openMemberDetails(branchId, detail, member),
              ),
            ],
          ],
        ],
      ),
    );
  }

  // 2. Thẻ Chi Nhánh Con Hỗ Trợ Thu Gọn / Mở Rộng (Collapse/Expand) (US-29, Task #110)
  Widget _buildChildBranchColumn({
    required BuildContext context,
    required BranchTreeNodeDto child,
    required bool isWide,
    required String currentMemberId,
    required String currentUserName,
    required String activeBranchId,
    required BranchTreeNodeDto rootTree,
  }) {
    const kPrimaryColor = AppColors.primary;
    final isCollapsed = _collapsedBranchIds.contains(child.branchId);

    final childMembersAsync = ref.watch(branchMembersProvider(child.branchId));
    final childMembers = childMembersAsync.value ?? [];

    final effectiveRepresentative =
        (child.representativeName != null &&
            child.representativeName!.trim().isNotEmpty)
        ? child.representativeName!
        : (childMembers
                  .firstWhereOrNull(
                    (m) =>
                        m.roleInBranch.contains('Trưởng') ||
                        m.generation == child.generationLevel,
                  )
                  ?.fullName ??
              (childMembers.isNotEmpty
                  ? childMembers.first.fullName
                  : 'Chưa cập nhật'));

    final isChildCurrentUser =
        currentMemberId == child.representativeId ||
        currentUserName == child.representativeName ||
        currentUserName == effectiveRepresentative;

    final subMembers =
        childMembers
            .where(
              (m) =>
                  m.memberId != child.representativeId &&
                  m.fullName != effectiveRepresentative,
            )
            .toList()
          ..sort((a, b) => a.generation.compareTo(b.generation));

    final childUiDetail = BranchUiDetail(
      id: child.branchId,
      name: child.branchName,
      badge: isChildCurrentUser
          ? '★ VỊ TRÍ CỦA BẠN • TRƯỞNG CHI'
          : 'Chi ${child.branchName} • Đời ${child.generationLevel}',
      code: child.branchId,
      representative: effectiveRepresentative,
      representativeSubtext: 'Đại diện Chi • Đời ${child.generationLevel}',
      representativeId: child.representativeId,
      memberCount: child.memberCount,
      activatedMemberCount: childMembers.where((m) => m.isActivated).isNotEmpty
          ? childMembers.where((m) => m.isActivated).length
          : child.memberCount,
      fundAmount: '0 đ',
      description: 'Chi nhánh trực thuộc phả hệ dòng họ.',
      members: childMembers,
      isRoot: false,
    );

    final session = ref.watch(dualRbacSessionProvider);
    final canTransferThisBranch =
        session.canTransferGenealogyNodes &&
        session.canManageBranch(
          branchId: child.branchId,
          representativeId: child.representativeId,
          representativeName: effectiveRepresentative,
        );

    return SizedBox(
      width: 320,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildBranchNodeCard(
            context: context,
            detail: childUiDetail,
            isSelected:
                activeBranchId == child.branchId && _selectedMember == null,
            isWide: isWide,
            isCurrentUser: isChildCurrentUser,
            isCollapsed: isCollapsed,
            isHighlighted: _highlightedBranchId == child.branchId,
            onSelect: () =>
                _handleSelectBranch(child.branchId, childUiDetail, isWide),
            onToggleCollapse: () => _toggleBranchCollapse(child.branchId),
            onShowPopover: () =>
                _showNodePopover(context, childUiDetail, rootTree),
            onTransfer: canTransferThisBranch
                ? () => _showTransferDialog(
                    rootTree,
                    initialBranchId: child.branchId,
                  )
                : null,
          ),

          // Render nhánh con và thành viên nếu KHÔNG bị thu gọn (Collapse/Expand)
          if (!isCollapsed && _isFullTreeExpanded) ...[
            if (subMembers.isNotEmpty) ...[
              for (final member in subMembers) ...[
                Container(width: 2, height: 16, color: kPrimaryColor),
                _buildSubGenerationCard(
                  generation: 'Đời ${member.generation}',
                  title: member.fullName,
                  subtitle: member.birthDeathInfo ?? 'Thành viên phả hệ',
                  color: kPrimaryColor,
                  isSelected: _selectedMember?.memberId == member.memberId,
                  isHighlighted: _highlightedMemberId == member.memberId,
                  onTap: () =>
                      _openMemberDetails(child.branchId, childUiDetail, member),
                ),
              ],
            ],

            // Đệ quy nhánh cháu chắt nếu có
            if (child.children.isNotEmpty) ...[
              Container(width: 2, height: 20, color: kPrimaryColor),
              for (final grandChild in child.children)
                _buildChildBranchColumn(
                  context: context,
                  child: grandChild,
                  isWide: isWide,
                  currentMemberId: currentMemberId,
                  currentUserName: currentUserName,
                  activeBranchId: activeBranchId,
                  rootTree: rootTree,
                ),
            ],
          ],
        ],
      ),
    );
  }

  // 2. Branch Node Card (Chi 1, Chi 2, ...)
  Widget _buildBranchNodeCard({
    required BuildContext context,
    required BranchUiDetail detail,
    required bool isSelected,
    required bool isWide,
    required bool isCollapsed,
    required VoidCallback onSelect,
    required VoidCallback onToggleCollapse,
    required VoidCallback onShowPopover,
    VoidCallback? onTransfer,
    bool isCurrentUser = false,
    bool isHighlighted = false,
  }) {
    const kPrimaryColor = AppColors.primary;
    const kBorderColor = AppColors.border;

    return Container(
      width: 320,
      decoration: BoxDecoration(
        color: isCurrentUser ? AppColors.primarySoft : AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isHighlighted
              ? const Color(0xFFFFD700)
              : (isCurrentUser
                    ? AppColors.gold
                    : (isSelected ? kPrimaryColor : kBorderColor)),
          width: isHighlighted ? 3 : (isCurrentUser || isSelected ? 2 : 1),
        ),
        boxShadow: isHighlighted
            ? [
                BoxShadow(
                  color: AppColors.goldBright.withValues(alpha: 0.4),
                  blurRadius: 16,
                  offset: const Offset(0, 3),
                ),
              ]
            : AppShadows.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    detail.badge,
                    style: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontFamilyFallback: ['Segoe UI Symbol', 'Arial'],
                      fontSize: 10.5,
                      fontWeight: FontWeight.bold,
                      color: kPrimaryColor,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                // Nút Collapse/Expand theo từng nhánh (US-29, Task #110)
                InkWell(
                  onTap: onToggleCollapse,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: isCollapsed
                          ? const Color(0xFFE8DEF8)
                          : const Color(0xFFF0EDEB),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isCollapsed
                              ? Icons.add_circle_outline
                              : Icons.remove_circle_outline,
                          size: 13,
                          color: kPrimaryColor,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          isCollapsed ? 'Mở nhánh' : 'Thu gọn',
                          style: const TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.bold,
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

          // Main Info
          InkWell(
            onTap: onSelect,
            onDoubleTap: onShowPopover,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: const Color(0xFFF0EDEB),
                    child: const Icon(
                      Icons.person,
                      color: kPrimaryColor,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          detail.representative,
                          style: const TextStyle(
                            fontFamily: 'Merriweather',
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1C1C1A),
                          ),
                        ),
                        Text(
                          detail.name,
                          style: const TextStyle(
                            fontFamily: 'Plus Jakarta Sans',
                            fontSize: 12,
                            color: Color(0xFF6B584E),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Member stats & Actions
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Color(0xFFF0EDEB))),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${detail.memberCount} thành viên',
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF54433E),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.info_outline,
                        size: 16,
                        color: kPrimaryColor,
                      ),
                      onPressed: onShowPopover,
                      tooltip: 'Xem tóm tắt (Popover)',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                    if (onTransfer != null) ...[
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(
                          Icons.swap_horiz,
                          size: 17,
                          color: kPrimaryColor,
                        ),
                        onPressed: onTransfer,
                        tooltip: 'Điều chuyển nhánh',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 6),

          // [US-11] Thống kê đóng góp đệ quy trên Nút Nhánh Chi
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: BranchContributionPill(
              branchId: detail.id,
              branchName: detail.name,
              isRootBranch: false,
            ),
          ),

          // Footer Button
          InkWell(
            onTap: onSelect,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Color(0xFFF0EDEB))),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Xem bảng chi tiết',
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: kPrimaryColor,
                    ),
                  ),
                  Icon(Icons.arrow_forward, size: 14, color: kPrimaryColor),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 3. Sub-Generation Cards
  Widget _buildSubGenerationCard({
    required String generation,
    required String title,
    required String subtitle,
    required Color color,
    required bool isSelected,
    required VoidCallback onTap,
    bool isHighlighted = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 320,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isHighlighted
              ? AppColors.goldSoft
              : (isSelected ? AppColors.primarySoft : AppColors.surface),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isHighlighted
                ? AppColors.goldBright
                : (isSelected ? color : AppColors.border),
            width: isHighlighted ? 2.5 : (isSelected ? 2 : 1),
          ),
          boxShadow: [
            BoxShadow(
              color: isHighlighted
                  ? const Color(0xFFFFD700).withValues(alpha: 0.3)
                  : Colors.black.withValues(alpha: 0.03),
              blurRadius: isHighlighted ? 12 : 4,
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                generation,
                style: TextStyle(
                  fontFamily: 'JetBrains Mono',
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: 'Merriweather',
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1C1C1A),
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF6B584E),
                    ),
                  ),
                ],
              ),
            ),
            if (isHighlighted)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFD700),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Tìm kiếm',
                  style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold),
                ),
              )
            else if (isSelected)
              const Icon(
                Icons.check_circle,
                size: 16,
                color: Color(0xFF006E2A),
              ),
          ],
        ),
      ),
    );
  }
}
