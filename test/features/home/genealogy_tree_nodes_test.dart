import 'dart:typed_data';

import 'package:familyfund_app/features/home/presentation/widgets/genealogy_member_avatar.dart';
import 'package:familyfund_app/features/home/presentation/widgets/genealogy_tree_connectors.dart';
import 'package:familyfund_app/features/home/presentation/widgets/genealogy_tree_nodes.dart';
import 'package:familyfund_app/features/member_media/presentation/providers/member_media_providers.dart';
import 'package:familyfund_app/features/member_media/presentation/widgets/private_media_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'GenealogyMemberAvatar renders default vector silhouette when avatarUrl is null and PrivateMediaImage when provided',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            mediaContentProvider((
              memberId: 'MEM_02',
              attachmentId: null,
              version: '/api/v1/members/MEM_02/avatar'.hashCode,
            )).overrideWith((ref) => Future.value(Uint8List(0))),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: Column(
                children: [
                  GenealogyMemberAvatar(
                    memberId: 'MEM_01',
                    avatarUrl: null,
                    fullName: 'Nguyễn Văn A',
                    size: 52,
                    showRootBadge: true,
                  ),
                  GenealogyMemberAvatar(
                    memberId: 'MEM_02',
                    avatarUrl: '/api/v1/members/MEM_02/avatar',
                    fullName: 'Nguyễn Văn B',
                    size: 48,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(CustomPaint), findsWidgets);
      expect(find.byIcon(Icons.workspace_premium_outlined), findsOneWidget);
      expect(find.byType(PrivateMediaImage), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'RootAncestorNodeCard and BranchPortraitNodeCard expose expected labels and toggle callbacks',
    (WidgetTester tester) async {
      var rootCollapsedTaps = 0;
      var branchCollapsedTaps = 0;
      var branchSelectedTaps = 0;

      const memberLeaf = GenealogyTreeDisplayNode(
        id: 'MEM_LEAF',
        kind: GenealogyDisplayNodeKind.memberLeaf,
        pillLabel: 'Đời 3',
        fullName: 'Nguyễn Thị Thanh Hương',
        subtitle: 'Sinh 1995',
        branchName: 'Chi 1 - Nhánh Trưởng',
        branchId: 'BR_CHI_1',
        memberId: 'MEM_LEAF',
        generation: 3,
      );

      const branchNode = GenealogyTreeDisplayNode(
        id: 'BR_CHI_1',
        kind: GenealogyDisplayNodeKind.branchHead,
        pillLabel: 'Đời Thứ 2 • Chi 1',
        fullName: 'Nguyễn Văn Bình',
        subtitle: 'Đại diện Chi 1',
        branchName: 'Chi 1 - Nhánh Trưởng',
        branchId: 'BR_CHI_1',
        memberId: 'MEM_CHI_1_HEAD',
        generation: 2,
        descendantCount: 1,
        children: [memberLeaf],
      );

      const rootNode = GenealogyTreeDisplayNode(
        id: 'BR_ROOT',
        kind: GenealogyDisplayNodeKind.rootAncestor,
        rootTag: 'Thủy Tổ',
        fullName: 'Cụ Nguyễn Đức Minh',
        subtitle: '1845 – 1912',
        branchName: 'Chi Gốc (Đại Tôn)',
        branchId: 'BR_ROOT',
        memberId: 'MEM_KHOI_TO',
        generation: 1,
        isDeceased: true,
        descendantCount: 2,
        children: [branchNode],
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RootAncestorNodeCard(
                    node: rootNode,
                    isCollapsed: false,
                    isSelected: false,
                    isHighlighted: false,
                    onTap: () {},
                    onDoubleTap: () {},
                    onToggleCollapse: () => rootCollapsedTaps++,
                  ),
                  BranchPortraitNodeCard(
                    node: branchNode,
                    isCollapsed: false,
                    isSelected: true,
                    isHighlighted: false,
                    onTap: () => branchSelectedTaps++,
                    onDoubleTap: () {},
                    onToggleCollapse: () => branchCollapsedTaps++,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('genealogy-root-card')), findsOneWidget);
      expect(find.text('Thủy Tổ'), findsOneWidget);
      expect(find.text('Cụ Nguyễn Đức Minh'), findsOneWidget);
      expect(find.text('1845 – 1912'), findsOneWidget);
      expect(find.text('Đời Thứ 2 • Chi 1'), findsOneWidget);
      expect(find.text('Nguyễn Văn Bình'), findsOneWidget);
      expect(find.text('1 con cháu'), findsOneWidget);

      await tester.tap(find.byTooltip('Thu gọn đời sau'));
      await tester.pump();
      expect(rootCollapsedTaps, 1);

      await tester.tap(find.byTooltip('Thu gọn nhánh'));
      await tester.pump();
      expect(branchCollapsedTaps, 1);

      await tester.tap(find.text('Nguyễn Văn Bình'));
      await tester.pump(const Duration(milliseconds: 350));
      expect(branchSelectedTaps, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'GenealogyRecursiveSubtree fans out multi-level descendants cleanly on Desktop and Mobile',
    (WidgetTester tester) async {
      const grandChild1 = GenealogyTreeDisplayNode(
        id: 'MEM_G4_1',
        kind: GenealogyDisplayNodeKind.memberLeaf,
        pillLabel: 'Đời 4',
        fullName: 'Nguyễn Đức Huy',
        subtitle: 'Sinh 1996',
        branchName: 'Phân Chi 2A',
        branchId: 'BR_2A',
        memberId: 'MEM_G4_1',
        generation: 4,
      );
      const grandChild2 = GenealogyTreeDisplayNode(
        id: 'MEM_G4_2',
        kind: GenealogyDisplayNodeKind.memberLeaf,
        pillLabel: 'Đời 4',
        fullName: 'Nguyễn Bảo Trâm',
        subtitle: 'Sinh 2002',
        branchName: 'Phân Chi 2A',
        branchId: 'BR_2A',
        memberId: 'MEM_G4_2',
        generation: 4,
      );
      const subBranch = GenealogyTreeDisplayNode(
        id: 'BR_2A',
        kind: GenealogyDisplayNodeKind.branchHead,
        pillLabel: 'Đời Thứ 3 • Phân Chi 2A',
        fullName: 'Nguyễn Hoàng Nam',
        subtitle: 'Đại diện Phân Chi 2A',
        branchName: 'Phân Chi 2A - Nhánh Nam',
        branchId: 'BR_2A',
        memberId: 'MEM_NAM',
        generation: 3,
        descendantCount: 2,
        children: [grandChild1, grandChild2],
      );
      const branch2 = GenealogyTreeDisplayNode(
        id: 'BR_CHI_2',
        kind: GenealogyDisplayNodeKind.branchHead,
        pillLabel: 'Đời Thứ 2 • Chi 2',
        fullName: 'Nguyễn Văn An',
        subtitle: 'Đại diện Chi 2',
        branchName: 'Chi 2 - Nhánh Giáp',
        branchId: 'BR_CHI_2',
        memberId: 'MEM_AN',
        generation: 2,
        descendantCount: 3,
        children: [subBranch],
      );
      const rootNode = GenealogyTreeDisplayNode(
        id: 'BR_ROOT',
        kind: GenealogyDisplayNodeKind.rootAncestor,
        rootTag: 'Thủy Tổ',
        fullName: 'Cụ Nguyễn Đức Minh',
        subtitle: '1845 – 1912',
        branchName: 'Chi Gốc (Đại Tôn)',
        branchId: 'BR_ROOT',
        memberId: 'MEM_MINH',
        generation: 1,
        isDeceased: true,
        descendantCount: 4,
        children: [branch2],
      );

      final fullWidth = measureGenealogySubtreeWidth(
        rootNode,
        collapsedIds: const {},
        isFullTreeExpanded: true,
      );
      expect(fullWidth, 2 * kMemberNodeWidth + kSiblingGap);

      final collapsedWidth = measureGenealogySubtreeWidth(
        rootNode,
        collapsedIds: const {'BR_2A'},
        isFullTreeExpanded: true,
      );
      expect(collapsedWidth, kRootNodeWidth);

      for (final size in const [Size(1280, 900), Size(390, 844)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SingleChildScrollView(
                    child: GenealogyRecursiveSubtree(
                      node: rootNode,
                      collapsedIds: const {},
                      isFullTreeExpanded: true,
                      onSelectNode: (_) {},
                      onToggleCollapse: (_) {},
                      onShowPopover: (_) {},
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byWidgetPredicate(
            (w) =>
                w is CustomPaint && w.painter is OrthogonalTreeConnectorPainter,
          ),
          findsWidgets,
        );
        expect(find.text('Nguyễn Đức Huy'), findsOneWidget);
        expect(find.text('Nguyễn Bảo Trâm'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'Root, Branch, and Member cards use pure white BoxDecoration fill and support GenerationBridge + parent-child member subtrees',
    (WidgetTester tester) async {
      const childMember = GenealogyTreeDisplayNode(
        id: 'MEM_CHILD',
        kind: GenealogyDisplayNodeKind.memberLeaf,
        pillLabel: 'Đời 4',
        fullName: 'Nguyễn Minh Con',
        subtitle: 'Sinh 2005',
        branchName: 'Chi 2 - Nhánh Giáp',
        branchId: 'BR_CHI_2',
        memberId: 'MEM_CHILD',
        generation: 4,
      );
      const parentMember = GenealogyTreeDisplayNode(
        id: 'MEM_PARENT',
        kind: GenealogyDisplayNodeKind.memberLeaf,
        pillLabel: 'Đời 3',
        fullName: 'Nguyễn Văn Cha',
        subtitle: 'Sinh 1980',
        branchName: 'Chi 2 - Nhánh Giáp',
        branchId: 'BR_CHI_2',
        memberId: 'MEM_PARENT',
        generation: 3,
        descendantCount: 1,
        children: [childMember],
      );
      const bridgeNode = GenealogyTreeDisplayNode(
        id: 'BR_CHI_2__BRIDGE_GEN_3',
        kind: GenealogyDisplayNodeKind.generationBridge,
        pillLabel: 'Đời 3',
        fullName: 'Đời Thứ 3',
        subtitle: 'Chưa rõ cha/mẹ',
        branchName: 'Chi 2 - Nhánh Giáp',
        branchId: 'BR_CHI_2',
        generation: 3,
        descendantCount: 1,
        children: [childMember],
      );
      const branchNode = GenealogyTreeDisplayNode(
        id: 'BR_CHI_2',
        kind: GenealogyDisplayNodeKind.branchHead,
        pillLabel: 'Đời Thứ 2 • Chi 2',
        fullName: 'Nguyễn Văn An',
        subtitle: 'Đại diện Chi 2',
        branchName: 'Chi 2 - Nhánh Giáp',
        branchId: 'BR_CHI_2',
        memberId: 'MEM_AN',
        generation: 2,
        descendantCount: 3,
        children: [parentMember, bridgeNode],
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SingleChildScrollView(
                  child: GenealogyRecursiveSubtree(
                    node: branchNode,
                    collapsedIds: const {},
                    isFullTreeExpanded: true,
                    onSelectNode: (_) {},
                    onToggleCollapse: (_) {},
                    onShowPopover: (_) {},
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify pure-white decoration on branch card and member card (no grey bleed).
      final branchCardFinder = find.byType(BranchPortraitNodeCard);
      final branchContainers = tester.widgetList<Container>(
        find.descendant(of: branchCardFinder, matching: find.byType(Container)),
      );
      expect(
        branchContainers.any(
          (c) =>
              c.decoration is BoxDecoration &&
              (c.decoration! as BoxDecoration).color == Colors.white,
        ),
        isTrue,
      );

      final memberCardFinder = find.byType(DescendantMemberNodeCard).first;
      final memberContainers = tester.widgetList<Container>(
        find.descendant(of: memberCardFinder, matching: find.byType(Container)),
      );
      expect(
        memberContainers.any(
          (c) =>
              c.decoration is BoxDecoration &&
              (c.decoration! as BoxDecoration).color == Colors.white,
        ),
        isTrue,
      );

      expect(find.byType(GenerationBridgeNode), findsOneWidget);
      expect(find.text('Chưa rõ cha/mẹ'), findsOneWidget);
      expect(find.text('1 con cháu'), findsOneWidget);
      expect(find.text('Nguyễn Minh Con'), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    },
  );
}
