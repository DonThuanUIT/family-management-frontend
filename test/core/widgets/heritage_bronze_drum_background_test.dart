import 'package:familyfund_app/core/theme/app_colors.dart';
import 'package:familyfund_app/core/widgets/heritage_bronze_drum_background.dart';
import 'package:familyfund_app/core/widgets/heritage_shell_scope.dart';
import 'package:familyfund_app/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:familyfund_app/features/auth/presentation/screens/pending_approval_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'HeritageBronzeDrumBackground renders cleanly on Desktop and Mobile without blocking taps',
    (WidgetTester tester) async {
      var tapCount = 0;

      for (final size in const [Size(1280, 800), Size(390, 844)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: HeritageBronzeDrumBackground(
                child: Center(
                  child: ElevatedButton(
                    onPressed: () => tapCount++,
                    child: const Text('Nút kiểm thử'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(Image), findsOneWidget);
        expect(find.byType(OverflowBox), findsAtLeastNWidgets(1));
        expect(
          find.ancestor(
            of: find.byType(Image),
            matching: find.byType(IgnorePointer),
          ),
          findsWidgets,
        );
        expect(
          find.ancestor(
            of: find.byType(Image),
            matching: find.byType(RepaintBoundary),
          ),
          findsWidgets,
        );

        await tester.tap(find.text('Nút kiểm thử'));
        await tester.pump();
        expect(tester.takeException(), isNull);
      }

      expect(tapCount, 2);
    },
  );

  testWidgets(
    'HeritageBronzeDrumBackground.forRoute adapts prominence for /home vs dense routes',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HeritageBronzeDrumBackground.forRoute(
              route: '/home',
              child: const Text('Phả Hệ'),
            ),
          ),
        ),
      );

      final homeBg = tester.widget<HeritageBronzeDrumBackground>(
        find.byType(HeritageBronzeDrumBackground),
      );
      expect(homeBg.opacity, 0.20);
      expect(homeBg.tintColor, AppColors.primary);
      expect(homeBg.alignment, Alignment.center);
      expect(homeBg.desktopMaxSize, 1040.0);
      expect(homeBg.offset, Offset.zero);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HeritageBronzeDrumBackground.forRoute(
              route: '/finance/ledger',
              child: const Text('Sổ Cái'),
            ),
          ),
        ),
      );

      final ledgerBg = tester.widget<HeritageBronzeDrumBackground>(
        find.byType(HeritageBronzeDrumBackground),
      );
      expect(ledgerBg.opacity, 0.17);
      expect(ledgerBg.tintColor, AppColors.primary);
      expect(ledgerBg.alignment, Alignment.center);
      expect(ledgerBg.desktopMaxSize, 980.0);
      expect(ledgerBg.offset, Offset.zero);
    },
  );

  testWidgets(
    'HeritageShellScope.scaffoldBackgroundColor returns transparent inside shell and canvas outside',
    (WidgetTester tester) async {
      late Color outsideColor;
      late Color insideColor;

      await tester.pumpWidget(
        MaterialApp(
          home: Column(
            children: [
              Builder(
                builder: (context) {
                  outsideColor = HeritageShellScope.scaffoldBackgroundColor(
                    context,
                  );
                  return const SizedBox.shrink();
                },
              ),
              HeritageShellScope(
                isInsideShell: true,
                child: Builder(
                  builder: (context) {
                    insideColor = HeritageShellScope.scaffoldBackgroundColor(
                      context,
                    );
                    return const SizedBox.shrink();
                  },
                ),
              ),
            ],
          ),
        ),
      );

      expect(outsideColor, AppColors.canvas);
      expect(insideColor, Colors.transparent);
    },
  );

  testWidgets(
    'ForgotPasswordScreen and PendingApprovalScreen wrap body with HeritageBronzeDrumBackground',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: ForgotPasswordScreen())),
      );
      await tester.pumpAndSettle();

      expect(find.byType(HeritageBronzeDrumBackground), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const MaterialApp(home: PendingApprovalScreen()));
      await tester.pumpAndSettle();

      expect(find.byType(HeritageBronzeDrumBackground), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
