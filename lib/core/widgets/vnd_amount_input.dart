import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

final _nonDigits = RegExp(r'[^0-9]');
final _vndFormat = NumberFormat('#,##0', 'vi_VN');

double? parseVndAmount(String input) =>
    double.tryParse(input.replaceAll(_nonDigits, ''));

class VndAmountFormatter extends TextInputFormatter {
  const VndAmountFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (!newValue.composing.isCollapsed) return newValue;
    final digits = newValue.text.replaceAll(_nonDigits, '');
    if (digits.isEmpty) return const TextEditingValue();
    final amount = int.tryParse(digits);
    if (amount == null || digits.length > 16) return oldValue;

    final formatted = _vndFormat.format(amount);
    final caret = newValue.selection.extentOffset;
    if (caret > 0 &&
        oldValue.text.length == newValue.text.length + 1 &&
        formatted == oldValue.text) {
      // Keep the cursor on the left of a deleted thousands separator.
      return newValue.copyWith(
        text: formatted,
        selection: TextSelection.collapsed(offset: caret),
      );
    }
    if (caret <= 0) {
      return TextEditingValue(
        text: formatted,
        selection: const TextSelection.collapsed(offset: 0),
      );
    }
    final digitsOnRight = newValue.text
        .substring(caret)
        .replaceAll(_nonDigits, '')
        .length;
    var offset = formatted.length;
    var skipped = 0;
    while (offset > 0 && skipped < digitsOnRight) {
      offset--;
      if (formatted[offset] != '.') skipped++;
    }
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}

class VndAmountSuffix extends StatelessWidget {
  const VndAmountSuffix({super.key});

  @override
  Widget build(BuildContext context) {
    return const ExcludeSemantics(
      child: Center(widthFactor: 1, heightFactor: 1, child: Text('₫')),
    );
  }
}
