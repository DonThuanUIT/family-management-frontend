import 'package:familyfund_app/core/widgets/heritage_bronze_drum_background.dart';
import 'package:familyfund_app/features/auth/presentation/screens/invite_code_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('extractInviteCodeFromInput', () {
    test('returns plain trimmed invite code unchanged', () {
      expect(extractInviteCodeFromInput('  RG5BZPUD  '), 'RG5BZPUD');
      expect(extractInviteCodeFromInput('CHI2-DOI5_01'), 'CHI2-DOI5_01');
    });

    test('returns null for empty or blank input', () {
      expect(extractInviteCodeFromInput(''), isNull);
      expect(extractInviteCodeFromInput('   '), isNull);
    });

    test('extracts code from standard URL query parameter', () {
      expect(
        extractInviteCodeFromInput('http://localhost:3000/join?code=RG5BZPUD'),
        'RG5BZPUD',
      );
      expect(
        extractInviteCodeFromInput(
          'https://familyfund.app/position-link?inviteCode=ABC12345',
        ),
        'ABC12345',
      );
    });

    test('extracts code from Flutter Web hash URL fragment', () {
      expect(
        extractInviteCodeFromInput(
          'http://localhost:63509/#/join?code=GEN98765',
        ),
        'GEN98765',
      );
      expect(
        extractInviteCodeFromInput(
          'http://localhost:63509/#/position-link?inviteCode=POS11223',
        ),
        'POS11223',
      );
    });

    test('returns null when URL has no code parameter (e.g. login page)', () {
      expect(
        extractInviteCodeFromInput('http://localhost:63509/#/login'),
        isNull,
      );
      expect(
        extractInviteCodeFromInput('https://familyfund.app/welcome'),
        isNull,
      );
    });
  });

  group('InviteCodeScreen UI', () {
    testWidgets('uses bronze drum background and removes fake QR button', (
      tester,
    ) async {
      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: InviteCodeScreen())),
      );

      expect(find.byType(HeritageBronzeDrumBackground), findsOneWidget);
      expect(find.text('Quét mã QR Thư Mời Gia Tộc'), findsNothing);
      expect(find.text('DK-CHI2-NHA-A-05'), findsNothing);
    });
  });
}
