import 'package:intl/intl.dart';

class AppFormatters {
  static final NumberFormat _money = NumberFormat('#,##0.00', 'en_US');
  static final NumberFormat _moneyTight = NumberFormat('#,##0', 'en_US');
  static final NumberFormat _precise = NumberFormat('#,##0.000', 'en_US');
  static final NumberFormat _percent = NumberFormat('0.00', 'en_US');

  static String money(double value, {bool compact = false}) {
    if (value.isNaN || value.isInfinite) return '0.00';
    return compact ? _moneyTight.format(value) : _money.format(value);
  }

  static String precise(double value) {
    if (value.isNaN || value.isInfinite) return '0.000';
    return _precise.format(value);
  }

  static String percent(double value, {bool withSign = false}) {
    if (value.isNaN || value.isInfinite) return '0.00%';
    final sign = withSign && value > 0 ? '+' : '';
    return '$sign${_percent.format(value)}%';
  }

  static String grams(double value) {
    if (value.isNaN || value.isInfinite) return '0.00';
    return _money.format(value);
  }

  static String dateTimeShort(DateTime dt) {
    return DateFormat('yyyy/MM/dd  HH:mm', 'en_US').format(dt);
  }

  static String timeShort(DateTime dt) {
    return DateFormat('HH:mm', 'en_US').format(dt);
  }
}
