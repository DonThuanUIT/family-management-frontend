import 'package:flutter_test/flutter_test.dart';
import 'package:familyfund_app/features/report/presentation/utils/report_file_saver.dart';

void main() {
  group('isSuccessfulFileSaveResult', () {
    test('returns false for null, empty, whitespace, or error sentinel', () {
      expect(isSuccessfulFileSaveResult(null), isFalse);
      expect(isSuccessfulFileSaveResult(''), isFalse);
      expect(isSuccessfulFileSaveResult('   '), isFalse);
      expect(isSuccessfulFileSaveResult('Something went wrong'), isFalse);
      expect(isSuccessfulFileSaveResult('something went wrong'), isFalse);
    });

    test('returns true for a saved file path or filename', () {
      expect(isSuccessfulFileSaveResult('/tmp/report.xlsx'), isTrue);
      expect(isSuccessfulFileSaveResult('bao-cao.pdf'), isTrue);
    });
  });
}
