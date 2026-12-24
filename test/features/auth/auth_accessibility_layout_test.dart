import 'package:familyfund_app/core/router/app_router.dart';
import 'package:familyfund_app/main.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

bool _bundledFontsLoaded = false;

Future<void> _ensureBundledAppFontsLoaded() async {
  if (_bundledFontsLoaded) return;
  const fontMap = {
    'JetBrains Mono': 'assets/fonts/JetBrainsMono-Variable.ttf',
    'Roboto': 'assets/fonts/BeVietnamPro-Regular.ttf',
    'Be Vietnam Pro': 'assets/fonts/BeVietnamPro-Regular.ttf',
    'MaterialIcons': 'fonts/MaterialIcons-Regular.otf',
  };
  for (final entry in fontMap.entries) {
    final loader = FontLoader(entry.key)..addFont(rootBundle.load(entry.value));
    await loader.load();
  }
  _bundledFontsLoaded = true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(_ensureBundledAppFontsLoaded);

  group('Auth routes accessibility layout checks', () {
    for (final width in [320, 390, 768, 1024, 1440]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets(
          '/login renders without overflow at ${width}px and ${scale}x text',
          (WidgetTester tester) async {
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = Size(
              width.toDouble(),
              width == 320 ? 568 : 844,
            );
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(tester.view.reset);
            addTearDown(
              tester.platformDispatcher.clearTextScaleFactorTestValue,
            );

            await tester.pumpWidget(
              ProviderScope(
                overrides: [
                  initialLocationProvider.overrideWithValue('/login'),
                ],
                child: const FamilyFundApp(),
              ),
            );
            await tester.pumpAndSettle();

            expect(find.text('Đăng Nhập Vào Dòng Họ'), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }

    for (final route in [
      'welcome',
      'register-creator',
      'invite-code',
      'forgot-password',
    ]) {
      for (final width in [320, 390, 1024, 1440]) {
        testWidgets(
          '/$route renders without overflow at ${width}px and 2.0x text',
          (WidgetTester tester) async {
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = Size(
              width.toDouble(),
              width == 320 ? 568 : 844,
            );
            tester.platformDispatcher.textScaleFactorTestValue = 2.0;
            addTearDown(tester.view.reset);
            addTearDown(
              tester.platformDispatcher.clearTextScaleFactorTestValue,
            );

            await tester.pumpWidget(
              ProviderScope(
                overrides: [
                  initialLocationProvider.overrideWithValue('/$route'),
                ],
                child: const FamilyFundApp(),
              ),
            );
            await tester.pumpAndSettle();

            expect(find.byType(FamilyFundApp), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  });
}
