import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Formats a text field as Rupiah while typing ("Rp1.250.000").
class CurrencyInputFormatter extends TextInputFormatter {
  static final NumberFormat _formatter =
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0);

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) {
      return newValue.copyWith(text: '');
    }

    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return newValue.copyWith(text: '');
    }

    final value = double.parse(digits);
    final formatted = _formatter.format(value).replaceAll(' ', '');

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }

  /// Returns the amount encoded in a formatted field value.
  static double parse(String text) {
    final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
    return double.tryParse(digits) ?? 0.0;
  }
}
