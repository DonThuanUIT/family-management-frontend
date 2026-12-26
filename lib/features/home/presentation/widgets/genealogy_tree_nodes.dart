import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../contribution/presentation/widgets/branch_contribution_pill.dart';
import '../../../genealogy/data/models/branch_models.dart';
import 'genealogy_member_avatar.dart';
import 'genealogy_tree_connectors.dart';

import '../../../../core/l10n/app_translator.dart';

const double kRootNodeWidth = 312.0;
const double kBranchNodeWidth = 198.0;
const double kMemberNodeWidth = 180.0;
const double kGenerationBridgeWidth = 148.0;
const double kNodeSlotMinHeight = 200.0;
const double kSiblingGap = 20.0;
const double kConnectorHeight = 40.0;

enum GenealogyDisplayNodeKind {
  rootAncestor,
  branchHead,
  memberLeaf,
  generationBridge,
}

/// Mô hình node hiển thị trên cây phả hệ nâng cấp (Thủy Tổ, Chi/Phân chi, Thành viên con/cháu).
class GenealogyTreeDisplayNode {
  final String id;
  final GenealogyDisplayNodeKind kind;
  final String? pillLabel;
  final String rootTag;
  final String fullName;
  final String subtitle;
  final String branchName;
  final String branchId;
  final String? memberId;
  final String? avatarUrl;
  final int generation;
  final bool isDeceased;
  final bool isCurrentUser;
  final int descendantCount;
  final BranchUiDetail? branchDetail;
  final BranchMemberItem? member;
  final List<GenealogyTreeDisplayNode> children;
  final bool canTransfer;

  const GenealogyTreeDisplayNode({
    required this.id,
    required this.kind,
    this.pillLabel,
    this.rootTag = 'Thủy Tổ',
    required this.fullName,
    required this.subtitle,
    required this.branchName,
    required this.branchId,
    this.memberId,
    this.avatarUrl,
    required this.generation,
    this.isDeceased = false,
    this.isCurrentUser = false,
    this.descendantCount = 0,
    this.branchDetail,
    this.member,
    this.children = const [],
    this.canTransfer = false,
  });

  double get ownWidth => switch (kind) {
    GenealogyDisplayNodeKind.rootAncestor => kRootNodeWidth,
    GenealogyDisplayNodeKind.branchHead => kBranchNodeWidth,
    GenealogyDisplayNodeKind.memberLeaf => kMemberNodeWidth,
    GenealogyDisplayNodeKind.generationBridge => kGenerationBridgeWidth,
  };
}

bool _areChildrenVisible(
  GenealogyTreeDisplayNode node, {
  required Set<String> collapsedIds,
  required bool isFullTreeExpanded,
}) {
  if (node.children.isEmpty) return false;
  if (node.kind == GenealogyDisplayNodeKind.generationBridge) return true;
  if (collapsedIds.contains(node.id)) return false;
  if (node.kind == GenealogyDisplayNodeKind.rootAncestor) return true;
  return isFullTreeExpanded;
}

/// Đo chiều rộng thực tế của một cây con dựa trên số nhánh/thành viên con cháu đang mở.
double measureGenealogySubtreeWidth(
  GenealogyTreeDisplayNode node, {
  required Set<String> collapsedIds,
  required bool isFullTreeExpanded,
}) {
  if (!_areChildrenVisible(
    node,
    collapsedIds: collapsedIds,
    isFullTreeExpanded: isFullTreeExpanded,
  )) {
    return node.ownWidth;
  }

  double childrenTotalWidth = 0;
  for (int i = 0; i < node.children.length; i++) {
    if (i > 0) childrenTotalWidth += kSiblingGap;
    childrenTotalWidth += measureGenealogySubtreeWidth(
      node.children[i],
      collapsedIds: collapsedIds,
      isFullTreeExpanded: isFullTreeExpanded,
    );
  }
  return math.max(node.ownWidth, childrenTotalWidth);
}

/// Widget đệ quy vẽ node hiện tại + đường nối vuông góc bo tròn + hàng cây con xòe ngang.
class GenealogyRecursiveSubtree extends StatelessWidget {
  final GenealogyTreeDisplayNode node;
  final Set<String> collapsedIds;
  final bool isFullTreeExpanded;
  final String? selectedBranchId;
  final String? selectedMemberId;
  final String? highlightedBranchId;
  final String? highlightedMemberId;
  final ValueChanged<GenealogyTreeDisplayNode> onSelectNode;
  final ValueChanged<GenealogyTreeDisplayNode> onToggleCollapse;
  final ValueChanged<GenealogyTreeDisplayNode> onShowPopover;

  const GenealogyRecursiveSubtree({
    super.key,
    required this.node,
    required this.collapsedIds,
    required this.isFullTreeExpanded,
    this.selectedBranchId,
    this.selectedMemberId,
    this.highlightedBranchId,
    this.highlightedMemberId,
    required this.onSelectNode,
    required this.onToggleCollapse,
    required this.onShowPopover,
  });

  bool _isSelected(GenealogyTreeDisplayNode item) {
    if (item.kind == GenealogyDisplayNodeKind.memberLeaf) {
      return selectedMemberId != null && selectedMemberId == item.memberId;
    }
    return selectedMemberId == null && selectedBranchId == item.branchId;
  }

  bool _isHighlighted(GenealogyTreeDisplayNode item) {
    if (item.kind == GenealogyDisplayNodeKind.memberLeaf ||
        item.kind == GenealogyDisplayNodeKind.rootAncestor) {
      return (highlightedMemberId != null &&
              highlightedMemberId == item.memberId) ||
          (highlightedBranchId != null &&
              highlightedBranchId == item.branchId &&
              item.kind == GenealogyDisplayNodeKind.rootAncestor);
    }
    return (highlightedMemberId != null &&
            highlightedMemberId == item.memberId) ||
        (highlightedBranchId != null && highlightedBranchId == item.branchId);
  }

  Widget _buildCard(GenealogyTreeDisplayNode item) {
    final isCollapsed = collapsedIds.contains(item.id);
    final isSelected = _isSelected(item);
    final isHighlighted = _isHighlighted(item);

    switch (item.kind) {
      case GenealogyDisplayNodeKind.rootAncestor:
        return RootAncestorNodeCard(
          node: item,
          isCollapsed: isCollapsed,
          isSelected: isSelected,
          isHighlighted: isHighlighted,
          onTap: () => onSelectNode(item),
          onDoubleTap: () => onShowPopover(item),
          onToggleCollapse: item.children.isNotEmpty
              ? () => onToggleCollapse(item)
              : null,
        );
      case GenealogyDisplayNodeKind.branchHead:
        return BranchPortraitNodeCard(
          node: item,
          isCollapsed: !isFullTreeExpanded || isCollapsed,
          isSelected: isSelected,
          isHighlighted: isHighlighted,
          onTap: () => onSelectNode(item),
          onDoubleTap: () => onShowPopover(item),
          onToggleCollapse: item.children.isNotEmpty
              ? () => onToggleCollapse(item)
              : null,
        );
      case GenealogyDisplayNodeKind.memberLeaf:
        return DescendantMemberNodeCard(
          node: item,
          isCollapsed: !isFullTreeExpanded || isCollapsed,
          isSelected: isSelected,
          isHighlighted: isHighlighted,
          onTap: () => onSelectNode(item),
          onDoubleTap: () => onShowPopover(item),
          onToggleCollapse: item.children.isNotEmpty
              ? () => onToggleCollapse(item)
              : null,
        );
      case GenealogyDisplayNodeKind.generationBridge:
        return GenerationBridgeNode(node: item);
    }
  }

  @override
  Widget build(BuildContext context) {
    final showChildren = _areChildrenVisible(
      node,
      collapsedIds: collapsedIds,
      isFullTreeExpanded: isFullTreeExpanded,
    );

    if (!showChildren) {
      return SizedBox(width: node.ownWidth, child: _buildCard(node));
    }

    final childWidths = [
      for (final child in node.children)
        measureGenealogySubtreeWidth(
          child,
          collapsedIds: collapsedIds,
          isFullTreeExpanded: isFullTreeExpanded,
        ),
    ];

    double childrenRowWidth = 0;
    for (int i = 0; i < childWidths.length; i++) {
      if (i > 0) childrenRowWidth += kSiblingGap;
      childrenRowWidth += childWidths[i];
    }

    final totalWidth = math.max(node.ownWidth, childrenRowWidth);
    final rowLeftOffset = (totalWidth - childrenRowWidth) / 2;
    final childCenterXs = <double>[];
    double cursor = rowLeftOffset;
    for (int i = 0; i < childWidths.length; i++) {
      childCenterXs.add(cursor + childWidths[i] / 2);
      cursor += childWidths[i] + kSiblingGap;
    }

    return SizedBox(
      width: totalWidth,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _buildCard(node),
          SizedBox(
            width: totalWidth,
            height: kConnectorHeight,
            child: CustomPaint(
              painter: OrthogonalTreeConnectorPainter(
                parentCenterX: totalWidth / 2,
                childCenterXs: childCenterXs,
              ),
            ),
          ),
          SizedBox(
            width: childrenRowWidth,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (int i = 0; i < node.children.length; i++) ...[
                  if (i > 0) const SizedBox(width: kSiblingGap),
                  GenealogyRecursiveSubtree(
                    node: node.children[i],
                    collapsedIds: collapsedIds,
                    isFullTreeExpanded: isFullTreeExpanded,
                    selectedBranchId: selectedBranchId,
                    selectedMemberId: selectedMemberId,
                    highlightedBranchId: highlightedBranchId,
                    highlightedMemberId: highlightedMemberId,
                    onSelectNode: onSelectNode,
                    onToggleCollapse: onToggleCollapse,
                    onShowPopover: onShowPopover,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Thẻ Thủy Tổ (đỉnh cây): nền trắng sạch, viền vàng ánh kim `#E6B84D`,
/// avatar tròn viền vàng + huy hiệu, tag `Thủy Tổ`, năm sinh/mất và nút tròn `−`/`+`.
class RootAncestorNodeCard extends StatelessWidget {
  final GenealogyTreeDisplayNode node;
  final bool isCollapsed;
  final bool isSelected;
  final bool isHighlighted;
  final VoidCallback onTap;
  final VoidCallback onDoubleTap;
  final VoidCallback? onToggleCollapse;

  const RootAncestorNodeCard({
    super.key,
    required this.node,
    required this.isCollapsed,
    required this.isSelected,
    required this.isHighlighted,
    required this.onTap,
    required this.onDoubleTap,
    this.onToggleCollapse,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = isHighlighted
        ? const Color(0xFFFFD700)
        : (isSelected ? AppColors.primary : const Color(0xFFEAB308));
    final borderWidth = isHighlighted ? 2.8 : (isSelected ? 2.2 : 1.8);

    return Container(
      key: const ValueKey('genealogy-root-card'),
      width: kRootNodeWidth,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: [
          BoxShadow(
            color: isHighlighted
                ? AppColors.goldBright.withValues(alpha: 0.36)
                : const Color(0x26D4A017),
            blurRadius: isHighlighted ? 20 : 14,
            offset: const Offset(0, 4),
          ),
          const BoxShadow(
            color: Color(0x0D1B1715),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: onTap,
                      onDoubleTap: onDoubleTap,
                      borderRadius: BorderRadius.circular(12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          GenealogyMemberAvatar(
                            memberId: node.memberId,
                            avatarUrl: node.avatarUrl,
                            fullName: node.fullName,
                            size: 54,
                            showRootBadge: true,
                            borderColor: const Color(0xFFE6B84D),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF7DF94),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    appTr(node.rootTag),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: AppTypography.sans,
                                      fontFamilyFallback: [
                                        'Segoe UI Symbol',
                                        'Arial',
                                      ],
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF5C3D08),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  node.fullName,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: AppTypography.serif,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.ink,
                                    height: 1.25,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  node.subtitle,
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
                        ],
                      ),
                    ),
                  ),
                  if (onToggleCollapse != null) ...[
                    const SizedBox(width: 8),
                    _CircleToggleButton(
                      isCollapsed: isCollapsed,
                      tooltip: isCollapsed
                          ? appTr('Mở toàn bộ đời sau')
                          : appTr('Thu gọn đời sau'),
                      onTap: onToggleCollapse!,
                    ),
                  ],
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: BranchContributionPill(
                  branchId: node.branchId,
                  branchName: node.branchName,
                  isRootBranch: true,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Thẻ Chi / Phân chi dáng dọc: pill `Đời Thứ X • Chi Y` nổi phía trên,
/// avatar tròn giữa, họ tên, vai trò / tên chi, đếm `X con cháu` và nút `−`/`+`.
class BranchPortraitNodeCard extends StatelessWidget {
  final GenealogyTreeDisplayNode node;
  final bool isCollapsed;
  final bool isSelected;
  final bool isHighlighted;
  final VoidCallback onTap;
  final VoidCallback onDoubleTap;
  final VoidCallback? onToggleCollapse;

  const BranchPortraitNodeCard({
    super.key,
    required this.node,
    required this.isCollapsed,
    required this.isSelected,
    required this.isHighlighted,
    required this.onTap,
    required this.onDoubleTap,
    this.onToggleCollapse,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = isHighlighted
        ? const Color(0xFFFFD700)
        : (isSelected
              ? AppColors.primary
              : (node.isCurrentUser ? AppColors.gold : AppColors.border));
    final borderWidth = isHighlighted
        ? 2.8
        : (isSelected || node.isCurrentUser ? 1.8 : 1.0);

    return SizedBox(
      width: kBranchNodeWidth,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (node.pillLabel != null && node.pillLabel!.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: !isCollapsed
                    ? const Color(0xFFFCE4E4)
                    : const Color(0xFFEBEAE8),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                node.pillLabel!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: AppTypography.sans,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: !isCollapsed
                      ? const Color(0xFF9B2C2C)
                      : AppColors.inkSecondary,
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          Container(
            width: kBranchNodeWidth,
            constraints: const BoxConstraints(minHeight: kNodeSlotMinHeight),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor, width: borderWidth),
              boxShadow: isHighlighted
                  ? [
                      BoxShadow(
                        color: AppColors.goldBright.withValues(alpha: 0.38),
                        blurRadius: 16,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : AppShadows.cardShadow,
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 16, 14, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      onTap: onTap,
                      onDoubleTap: onDoubleTap,
                      borderRadius: BorderRadius.circular(12),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GenealogyMemberAvatar(
                            memberId: node.memberId,
                            avatarUrl: node.avatarUrl,
                            fullName: node.fullName,
                            size: 52,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            node.fullName,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: AppTypography.serif,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                              height: 1.28,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            node.subtitle,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 12,
                              color: AppColors.inkSecondary,
                            ),
                          ),
                          if (node.branchName.trim().isNotEmpty &&
                              node.branchName.trim() !=
                                  node.subtitle.trim()) ...[
                            const SizedBox(height: 2),
                            Text(
                              node.branchName,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: AppTypography.sans,
                                fontSize: 11,
                                color: AppColors.inkMuted,
                              ),
                            ),
                          ],
                          if (node.isCurrentUser) ...[
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.goldSoft,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: AppColors.goldBright),
                              ),
                              child: Text(
                                node.generation == 1
                                    ? appTr('★ VỊ TRÍ CỦA BẠN • TRƯỞNG TỘC')
                                    : appTr('★ VỊ TRÍ CỦA BẠN'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: AppTypography.sans,
                                  fontFamilyFallback: [
                                    'Segoe UI Symbol',
                                    'Arial',
                                  ],
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.goldText,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: BranchContributionPill(
                        branchId: node.branchId,
                        branchName: node.branchName,
                        isRootBranch: false,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Divider(height: 1, color: Color(0xFFF1ECE6)),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: onTap,
                            child: Text(
                              appTr('${node.descendantCount} con cháu'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: AppTypography.sans,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: AppColors.inkSecondary,
                              ),
                            ),
                          ),
                        ),
                        if (onToggleCollapse != null)
                          _CircleToggleButton(
                            isCollapsed: isCollapsed,
                            tooltip: isCollapsed
                                ? appTr('Mở nhánh')
                                : appTr('Thu gọn nhánh'),
                            size: 30,
                            onTap: onToggleCollapse!,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Thẻ thành viên con/cháu dáng dọc gọn (`~180px`):
/// nền trắng tinh, pill đời nổi phía trên, avatar thật/mặc định ở giữa, năm sinh/mất
/// và hỗ trợ thu gọn/mở rộng nhánh con trực hệ khi thành viên đó có con/cháu bên dưới.
class DescendantMemberNodeCard extends StatelessWidget {
  final GenealogyTreeDisplayNode node;
  final bool isCollapsed;
  final bool isSelected;
  final bool isHighlighted;
  final VoidCallback onTap;
  final VoidCallback? onDoubleTap;
  final VoidCallback? onToggleCollapse;

  const DescendantMemberNodeCard({
    super.key,
    required this.node,
    this.isCollapsed = false,
    required this.isSelected,
    required this.isHighlighted,
    required this.onTap,
    this.onDoubleTap,
    this.onToggleCollapse,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = isHighlighted
        ? const Color(0xFFFFD700)
        : (isSelected
              ? AppColors.primary
              : (node.isCurrentUser
                    ? AppColors.gold
                    : const Color(0xFFE5DDD5)));
    final borderWidth = isHighlighted
        ? 2.6
        : (isSelected || node.isCurrentUser ? 1.8 : 1.1);

    return SizedBox(
      width: kMemberNodeWidth,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (node.pillLabel != null && node.pillLabel!.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 11,
                vertical: 3.5,
              ),
              decoration: BoxDecoration(
                color: !isCollapsed && onToggleCollapse != null
                    ? const Color(0xFFFCE4E4)
                    : const Color(0xFFF1ECE6),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                node.pillLabel!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: AppTypography.sans,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: !isCollapsed && onToggleCollapse != null
                      ? const Color(0xFF9B2C2C)
                      : AppColors.inkSecondary,
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          Container(
            width: kMemberNodeWidth,
            constraints: const BoxConstraints(minHeight: kNodeSlotMinHeight),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor, width: borderWidth),
              boxShadow: isHighlighted
                  ? [
                      BoxShadow(
                        color: AppColors.goldBright.withValues(alpha: 0.36),
                        blurRadius: 14,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : AppShadows.cardShadow,
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      onTap: onTap,
                      onDoubleTap: onDoubleTap,
                      borderRadius: BorderRadius.circular(12),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GenealogyMemberAvatar(
                            memberId: node.memberId,
                            avatarUrl: node.avatarUrl,
                            fullName: node.fullName,
                            size: 46,
                          ),
                          const SizedBox(height: 9),
                          Text(
                            node.fullName,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: AppTypography.serif,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            node.subtitle,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 11.5,
                              color: AppColors.inkSecondary,
                            ),
                          ),
                          if (node.isCurrentUser) ...[
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.goldSoft,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: AppColors.goldBright),
                              ),
                              child: Text(
                                appTr('★ VỊ TRÍ CỦA BẠN'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: AppTypography.sans,
                                  fontFamilyFallback: [
                                    'Segoe UI Symbol',
                                    'Arial',
                                  ],
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.goldText,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Divider(height: 1, color: Color(0xFFF1ECE6)),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: onTap,
                            child: Text(
                              onToggleCollapse != null
                                  ? appTr('${node.descendantCount} con cháu')
                                  : (node.isDeceased
                                        ? appTr('Đã mất')
                                        : appTr('Đương sống')),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: AppTypography.sans,
                                fontSize: 11,
                                fontWeight: onToggleCollapse != null
                                    ? FontWeight.w500
                                    : FontWeight.w400,
                                color: AppColors.inkMuted,
                              ),
                            ),
                          ),
                        ),
                        if (onToggleCollapse != null)
                          _CircleToggleButton(
                            isCollapsed: isCollapsed,
                            tooltip: isCollapsed
                                ? appTr('Mở nhánh')
                                : appTr('Thu gọn nhánh'),
                            size: 26,
                            onTap: onToggleCollapse!,
                          )
                        else
                          GestureDetector(
                            onTap: onTap,
                            child: Container(
                              width: 24,
                              height: 24,
                              decoration: const BoxDecoration(
                                color: Color(0xFFF5F2EE),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.arrow_forward_rounded,
                                size: 13,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Nút nối trung gian giữ đúng tầng Đời khi dữ liệu cũ chưa gắn `parent_member_id`
/// cho thế hệ liền kề phía trên (VD: thành viên Đời 4/5 nằm trực tiếp dưới Chi Đời 2).
class GenerationBridgeNode extends StatelessWidget {
  final GenealogyTreeDisplayNode node;

  const GenerationBridgeNode({super.key, required this.node});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: kGenerationBridgeWidth,
      height: kNodeSlotMinHeight + 36,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: Center(
              child: Container(width: 1.6, color: const Color(0xFF96736E)),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFD8CBC0), width: 1.1),
              boxShadow: AppShadows.cardShadow,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  appTr('Đời Thứ ${node.generation}'),
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  appTr('Chưa rõ cha/mẹ'),
                  style: TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 10,
                    color: AppColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CircleToggleButton extends StatelessWidget {
  final bool isCollapsed;
  final String tooltip;
  final double size;
  final VoidCallback onTap;

  const _CircleToggleButton({
    required this.isCollapsed,
    required this.tooltip,
    this.size = 34,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: const Color(0xFFF5F2EE),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          hoverColor: const Color(0xFFEAE4DA),
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(
              isCollapsed ? Icons.add_rounded : Icons.remove_rounded,
              size: size * 0.56,
              color: AppColors.inkSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
