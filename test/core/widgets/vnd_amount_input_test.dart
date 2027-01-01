import 'package:familyfund_app/core/widgets/vnd_amount_input.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const formatter = VndAmountFormatter();

  group('VndAmountFormatter & parseVndAmount', () {
    test('preserves leading minus sign and parses negative amounts', () {
      final minusOnly = formatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(
          text: '-',
          selection: TextSelection.collapsed(offset: 1),
        ),
      );
      expect(minusOnly.text, '-');
      expect(parseVndAmount(minusOnly.text), isNull);

      final formatted = formatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(
          text: '-50000',
          selection: TextSelection.collapsed(offset: 6),
        ),
      );
      expect(formatted.text, '-50.000');
      expect(parseVndAmount(formatted.text), -50000.0);
    });

    test(
      'parses formatted positive amounts accurately without 1000x error',
      () {
        final formatted = formatter.formatEditUpdate(
          TextEditingValue.empty,
          const TextEditingValue(
            text: '500000',
            selection: TextSelection.collapsed(offset: 6),
          ),
        );
        expect(formatted.text, '500.000');
        expect(parseVndAmount(formatted.text), 500000.0);
        expect(parseVndAmount('0'), 0.0);
      },
    );
  });
}
