import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Maps both selection endpoints by digit count, even when grouping changes.
class VietnameseThousandDotFormatter extends TextInputFormatter {
  const VietnameseThousandDotFormatter({this.maxDigits = 14});
  final int maxDigits;
  static final _nonDigits = RegExp(r'[^0-9]');
  static final _groups = RegExp(r'(?<=[0-9])(?=(?:[0-9]{3})+$)');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final raw = newValue.text;
    final digits = raw.replaceAll(_nonDigits, '');
    if (digits.length > maxDigits) return oldValue;
    final text = digits.replaceAll(_groups, '.');
    int map(int offset) {
      if (offset < 0) return text.length;
      var remaining = raw
          .substring(0, offset.clamp(0, raw.length))
          .replaceAll(_nonDigits, '')
          .length;
      var index = 0;
      while (remaining > 0 && index < text.length) {
        if (text[index++] != '.') remaining--;
      }
      // Forward delete on a separator should advance past it.
      if (index < text.length &&
          text[index] == '.' &&
          oldValue.selection.isCollapsed &&
          oldValue.selection.baseOffset == offset &&
          oldValue.text.length == raw.length + 1 &&
          oldValue.text == text) {
        index++;
      }
      return index;
    }

    return TextEditingValue(
      text: text,
      selection: TextSelection(
        baseOffset: map(newValue.selection.baseOffset),
        extentOffset: map(newValue.selection.extentOffset),
      ),
    );
  }
}

/// Keep the controller free of currency symbols. Read [amount] on submit.
class VndCurrencyTextFormField extends StatelessWidget {
  const VndCurrencyTextFormField({
    super.key,
    required this.controller,
    this.decoration = const InputDecoration(),
    this.enabled = true,
    this.readOnly = false,
    this.validator,
    this.onChanged,
  });
  final TextEditingController controller;
  final InputDecoration decoration;
  final bool enabled, readOnly;
  final FormFieldValidator<String>? validator;
  final ValueChanged<int?>? onChanged;
  static int? amount(String text) => int.tryParse(text.replaceAll('.', ''));

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    enabled: enabled,
    readOnly: readOnly,
    validator: validator,
    keyboardType: TextInputType.number,
    inputFormatters: const [VietnameseThousandDotFormatter()],
    onChanged: (value) => onChanged?.call(amount(value)),
    decoration: decoration.copyWith(
      suffixIcon: const IgnorePointer(
        child: Center(widthFactor: 1, heightFactor: 1, child: Text('₫')),
      ),
    ),
  );
}
