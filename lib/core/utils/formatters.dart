import 'package:intl/intl.dart';

abstract final class Formatters {
  static final _currency = NumberFormat.currency(
    symbol: r'$',
    decimalDigits: 2,
  );
  static final _dateTime = DateFormat('dd MMM yyyy, hh:mm a');

  static String currency(num value) => _currency.format(value);

  static String dateTime(DateTime value) => _dateTime.format(value);

  /// `1 item`, `3 items`.
  static String itemCount(int count) =>
      '$count ${count == 1 ? 'item' : 'items'}';

  static String capitalize(String value) => value.isEmpty
      ? value
      : value
            .split(RegExp('[-_ ]'))
            .map(
              (w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}',
            )
            .join(' ');
}
