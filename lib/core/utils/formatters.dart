import 'package:intl/intl.dart';

/// One place for money formatting so every screen shows amounts the same way.
class AppFormat {
  AppFormat._();

  static final NumberFormat currency = NumberFormat.currency(
    symbol: 'Rs ',
    decimalDigits: 2,
  );

  /// Compact form for tight spaces (chart labels, chips): "Rs 1.2K".
  static final NumberFormat compact = NumberFormat.compactCurrency(
    symbol: 'Rs ',
    decimalDigits: 1,
  );
}
