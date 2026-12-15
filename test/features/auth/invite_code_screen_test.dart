import 'package:familyfund_app/features/auth/presentation/screens/invite_code_screen.dart';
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
        extractInviteCodeFromInput(
          'http://localhost:3000/join?code=RG5BZPUD',
        ),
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
}
