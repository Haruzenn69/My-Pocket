import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Formats a text field as a Rupiah number while typing ("10.000").
///
/// The "Rp" prefix lives in the field decoration, so the editable text only
/// holds digits and thousand separators. That keeps cursor handling and IME
/// composition predictable (no re-inserted digits while deleting).
class CurrencyInputFormatter extends TextInputFormatter {
  static final NumberFormat _formatter =
      NumberFormat.decimalPattern('id_ID');

  /// Digits are capped so the value always fits in a double safely.
  static const _maxDigits = 15;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = _digitsOf(newValue.text);
    if (digits.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
        composing: TextRange.empty,
      );
    }

    final limited = digits.length > _maxDigits
        ? digits.substring(0, _maxDigits)
        : digits;
    final formatted = _formatter.format(double.parse(limited));

    // Keep the caret after the same number of digits it had before.
    final cursor = newValue.selection.baseOffset.clamp(
      0,
      newValue.text.length,
    );
    final digitsBeforeCursor = _digitsOf(
      newValue.text.substring(0, cursor),
    ).length;

    var offset = 0;
    var seen = 0;
    while (offset < formatted.length && seen < digitsBeforeCursor) {
      if (_isDigit(formatted.codeUnitAt(offset))) seen++;
      offset++;
    }
    while (offset < formatted.length && !_isDigit(formatted.codeUnitAt(offset))) {
      offset++;
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: offset),
      composing: TextRange.empty,
    );
  }

  /// Returns the amount encoded in a formatted field value.
  static double parse(String text) {
    final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
    return double.tryParse(digits) ?? 0.0;
  }

  static String _digitsOf(String text) =>
      text.replaceAll(RegExp(r'[^0-9]'), '');

  static bool _isDigit(int codeUnit) =>
      codeUnit >= 0x30 && codeUnit <= 0x39;
}
