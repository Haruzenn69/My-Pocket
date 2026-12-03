import 'package:intl/intl.dart';

/// Formats dates and Rupiah amounts consistently across the app.
class AppFormatters {
  AppFormatters._();

  static final DateFormat _isoDate = DateFormat('yyyy-MM-dd');
  static final DateFormat _shortDate = DateFormat('d MMM yyyy', 'id_ID');
  static final DateFormat _longDate = DateFormat('d MMMM yyyy', 'id_ID');
  static final NumberFormat _currency =
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  static String iso(DateTime date) => _isoDate.format(date);

  /// e.g. "3 Des 2026"
  static String shortDate(DateTime date) => _shortDate.format(date);

  /// e.g. "3 Desember 2026"
  static String longDate(DateTime date) => _longDate.format(date);

  /// e.g. "3 Des 2026 s/d 2 Jan 2027"
  static String dateRange(DateTime start, DateTime end) =>
      '${shortDate(start)} s/d ${shortDate(end)}';

  /// e.g. "Rp 1.250.000"
  static String rupiah(num amount) => _currency.format(amount);
}
