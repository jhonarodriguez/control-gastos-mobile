import 'package:intl/intl.dart';

class Formatters {
  static final NumberFormat _currencyCop = NumberFormat.currency(
    locale: 'es_CO',
    symbol: r'$',
    decimalDigits: 0,
  );

  static final DateFormat _dateTime = DateFormat('yyyy-MM-dd HH:mm');
  static final DateFormat _dateOnly = DateFormat('yyyy-MM-dd');

  static String money(num value) => _currencyCop.format(value);

  static String percent(double value) => '${(value * 100).toStringAsFixed(1)}%';

  static String dateTime(DateTime dateTime) => _dateTime.format(dateTime.toLocal());

  static String date(DateTime dateTime) => _dateOnly.format(dateTime.toLocal());
}
